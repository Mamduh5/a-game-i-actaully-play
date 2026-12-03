extends "res://dev/fixtures/wp23_local_identity_probe.gd"
## Repeat the qualified role exchange with the private invitation as its input.


func _open_local_host(local: ProfileLocalIdentity, args: PackedStringArray) -> void:
	var guest := _load_peer_key(args[4])
	if guest == null:
		_finish(false)
		return
	_host_id = local.certificate_fingerprint()
	var owner := NativeAdmission.new(_host_id, _run_id, EPOCH)
	var credential := owner.offer(1, guest, Time.get_ticks_msec(), _deadline)
	var issued := NativeSessionInvitation.create(ADDRESS, args[1].to_int(), EPOCH, 1, _run_id, _host_id,
		NativeJoinChallenge.key_fingerprint(guest), credential)
	credential.fill(0)
	_session = NativeSessionHost.new(owner, EPOCH, TIMEOUT)
	if (issued == null or _session.listen(issued.address, issued.port, local.signing_key(), local.certificate()) != OK
			or not _write(args[5], issued.to_text().to_ascii_buffer()) or not _write(args[6], PackedByteArray([1]))):
		_finish(false)
		return
	issued.clear_credential()
	print("WP06_SESSION_PHASE host-ready")


func _open_local_guest(local: ProfileLocalIdentity, args: PackedStringArray) -> void:
	var pin := NativeHostPin.reopen(args[4], args[5], args[6].hex_decode())
	_guest_key = local.signing_key()
	if pin == null or _guest_key == null:
		_finish(false)
		return
	var issued := NativeSessionInvitation.read_text(FileAccess.get_file_as_string(args[7]), pin.issuer,
		NativeJoinChallenge.key_fingerprint(_guest_key))
	if (issued == null or issued.generation != EPOCH or issued.seat != 1
			or _link.dial(issued.address, issued.port, pin.name, pin.certificate()) != OK):
		_finish(false)
		return
	_host_id = pin.issuer
	_run_id = issued.run
	_invitation = issued.credential_bytes()
	issued.clear_credential()
	print("WP06_SESSION_PHASE guest-ready")
