extends "res://dev/fixtures/wp06_session_probe.gd"
## The qualification driver supplies disposable local custody for each role.

const VALID_FROM := 1577836800
const VALID_UNTIL := 2051222400
const SELECTION_FILE := "selected-image.sha256"
const WRAP_FILE := "fixture.wrap"
const PUBLIC_FILE := "public.json"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 4 and args[0] == "republish-local":
		set_process(false)
		get_tree().quit(0 if _republish(args[1], args[2], args[3]) else 1)
		return
	if args.size() == 3 and args[0] == "inspect-local":
		set_process(false)
		get_tree().quit(0 if _reopen_local(args[1], args[2]) != null else 1)
		return
	if args.size() == 3 and args[0] == "reseal-local":
		set_process(false)
		get_tree().quit(0 if _stage_unselected_image(args[1], args[2]) else 1)
		return
	if args.size() == 3 and args[0] == "provision-local":
		set_process(false)
		get_tree().quit(0 if _provision_local(args[1], args[2]) else 1)
		return
	if args.size() == 5 and args[0] == "pair-local":
		set_process(false)
		var stored := NativeHostPin.enroll(args[2], FileAccess.get_file_as_bytes(args[1]), args[3], args[4].hex_decode())
		get_tree().quit(0 if stored == OK else 1)
		return
	if (args.is_empty() or not ((args[0] == "host" and args.size() == 7)
			or (args[0] == "guest" and args.size() == 8))):
		_finish(false)
		return
	_role = args[0]
	_mode = "paired"
	_deadline = Time.get_ticks_msec() + TIMEOUT
	var local := _reopen_local(args[2], args[3])
	if local == null:
		_finish(false)
		return
	if _role == "host":
		_open_local_host(local, args)
	else:
		_open_local_guest(local, args)


func _open_local_host(local: ProfileLocalIdentity, args: PackedStringArray) -> void:
	var guest := _load_peer_key(args[4])
	if guest == null:
		_finish(false)
		return
	_host_id = local.certificate_fingerprint()
	var owner := NativeAdmission.new(_host_id, _run_id, EPOCH)
	_invitation = owner.offer(1, guest, Time.get_ticks_msec(), _deadline)
	_session = NativeSessionHost.new(owner, EPOCH, TIMEOUT)
	if (_invitation.is_empty() or _session.listen(ADDRESS, args[1].to_int(), local.signing_key(), local.certificate()) != OK
			or not _write(args[5], _invitation) or not _write(args[6], PackedByteArray([1]))):
		_finish(false)
		return
	print("WP06_SESSION_PHASE host-ready")


func _open_local_guest(local: ProfileLocalIdentity, args: PackedStringArray) -> void:
	var pin := NativeHostPin.reopen(args[4], args[5], args[6].hex_decode())
	_guest_key = local.signing_key()
	_invitation = FileAccess.get_file_as_bytes(args[7])
	if (pin == null or _guest_key == null or _invitation.size() != NativeJoinChallenge.DIGEST_SIZE
			or _link.dial(ADDRESS, args[1].to_int(), pin.name, pin.certificate()) != OK):
		_finish(false)
		return
	_host_id = pin.issuer
	print("WP06_SESSION_PHASE guest-ready")


static func _provision_local(profile: String, directory: String) -> bool:
	if not directory.is_absolute_path() or not DirAccess.dir_exists_absolute(directory):
		return false
	var identity := ProfileLocalIdentity.generate(profile, VALID_FROM, VALID_UNTIL)
	if identity == null:
		return false
	var wrap := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var sealed := identity.seal(wrap)
	var selection: String
	if _ledger_selection_enabled():
		var store := ProfileStore.new()
		if store.open(profile, directory.path_join("profiles")) != ProfileStore.OpenResult.OPENED:
			return false
		var chosen := ProfileIdentityFile.select_for_profile(store, directory, sealed, wrap,
			identity.signing_fingerprint(), identity.certificate_fingerprint())
		if not store.close() or chosen.status != ProfileStore.CommitResult.COMMITTED:
			return false
		selection = ProfileMutation.sha256(sealed)
	else:
		selection = ProfileIdentityFile.publish(directory, sealed, wrap, profile,
			identity.signing_fingerprint(), identity.certificate_fingerprint())
	var key := identity.signing_key()
	var public := {"name": identity.paired_name(), "signer": identity.signing_fingerprint(),
		"certificate": identity.certificate_fingerprint().hex_encode()}
	return (not selection.is_empty() and key != null and key.save(directory.path_join("signer.pub"), true) == OK
		and _write(directory.path_join("host.crt"), identity.certificate_pem())
		and _write(directory.path_join(PUBLIC_FILE), JSON.stringify(public).to_ascii_buffer())
		and _write(directory.path_join(SELECTION_FILE), selection.to_ascii_buffer()) and _write(directory.path_join(WRAP_FILE), wrap))


static func _reopen_local(profile: String, directory: String) -> ProfileLocalIdentity:
	var wrap := FileAccess.get_file_as_bytes(directory.path_join(WRAP_FILE))
	if _ledger_selection_enabled():
		var store := ProfileStore.new()
		if store.open(profile, directory.path_join("profiles")) != ProfileStore.OpenResult.OPENED:
			return null
		var identity := ProfileIdentityFile.reopen_selected(store, directory, wrap)
		return identity if store.close() else null
	var public: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(PUBLIC_FILE)))
	if not public is Dictionary or not public.get("signer") is String or not public.get("certificate") is String:
		return null
	return ProfileIdentityFile.reopen(directory, FileAccess.get_file_as_string(directory.path_join(SELECTION_FILE)),
		wrap, profile, public["signer"], String(public["certificate"]).hex_decode())


static func _ledger_selection_enabled() -> bool:
	return OS.get_environment("AGIP_WP23_LEDGER_SELECTION") == "1"


static func _stage_unselected_image(profile: String, directory: String) -> bool:
	if not _ledger_selection_enabled():
		return false
	var local := _reopen_local(profile, directory)
	if local == null:
		return false
	var wrap := FileAccess.get_file_as_bytes(directory.path_join(WRAP_FILE))
	var image := local.seal(wrap)
	var signer := local.signing_fingerprint()
	var certificate := local.certificate_fingerprint()
	var alternative := ProfileIdentityFile.publish(directory, image, wrap, profile, signer, certificate)
	var store := ProfileStore.new()
	if alternative.is_empty() or store.open(profile, directory.path_join("profiles")) != ProfileStore.OpenResult.OPENED:
		return false
	var chosen := ProfileIdentityFile.select_for_profile(store, directory, image, wrap, signer, certificate)
	var unchanged: bool = chosen.status == ProfileStore.CommitResult.CONFLICT and store.checkpoint().generation == 1
	return store.close() and unchanged and _write(directory.path_join(SELECTION_FILE), alternative.to_ascii_buffer())


static func _republish(profile: String, source: String, destination: String) -> bool:
	var identity := _reopen_local(profile, source)
	if identity == null:
		return false
	var selection := FileAccess.get_file_as_string(source.path_join(SELECTION_FILE))
	if not ProfileMutation.valid_digest(selection):
		return false
	var image := FileAccess.get_file_as_bytes(source.path_join(selection + ".sealed-identity"))
	var key := FileAccess.get_file_as_bytes(source.path_join(WRAP_FILE))
	return ProfileIdentityFile.publish(destination, image, key, profile,
		identity.signing_fingerprint(), identity.certificate_fingerprint()) == selection
