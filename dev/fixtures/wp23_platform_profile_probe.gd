extends Node
## Exercise the real profile entry and identity button in separate native processes.

const SHELL := preload("res://src/app/main.tscn")
const Commit := ProfileStore.CommitResult
const ARMS := ["create", "reopen", "unavailable"]
const PROFILE := "platform-custody"


func _ready() -> void:
	_exercise.call_deferred()


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		get_tree().quit(2)
		return
	var arm := args[0]
	var app := SHELL.instantiate()
	get_tree().root.add_child(app)
	app.get_node("%ProfileName").text = PROFILE
	app.get_node("%OpenProfile").pressed.emit()
	var profile: ProfileStore = app._profile
	if profile == null:
		get_tree().quit(2)
		return
	var ticket := profile.open_directory().path_join(ProfileIdentityCustody.TICKET_FILE)
	var before := profile.checkpoint()
	var before_receipt := profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	var ticket_before := FileAccess.get_sha256(ticket) if FileAccess.file_exists(ticket) else ""
	var action: Button = app.get_node("%PrepareIdentity")
	var button_before := action.text
	var second := ProfileStore.new()
	var concurrent_open := second.open(PROFILE)
	var root := OS.get_environment("SystemRoot")
	if arm == "unavailable":
		OS.set_environment("SystemRoot", args[1].path_join("missing-inbox-provider"))
	action.pressed.emit()
	if arm == "unavailable":
		OS.set_environment("SystemRoot", root)
	var deadline := Time.get_ticks_msec() + 18000
	while app._identity_pending and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var selected := profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	var after := profile.checkpoint()
	var ticket_after := FileAccess.get_sha256(ticket) if FileAccess.file_exists(ticket) else ""
	var identity: ProfileLocalIdentity = app._local_identity
	var solo: Button = app.get_node("%StartSolo")
	var facts := {
		"before": Commit.keys()[before_receipt.status],
		"after": Commit.keys()[selected.status],
		"before_generation": before.get("generation", -1),
		"after_generation": after.get("generation", -1),
		"before_ticket": ticket_before,
		"after_ticket": ticket_after,
		"before_action": button_before,
		"after_action": action.text,
		"busy_profile": concurrent_open == ProfileStore.OpenResult.BUSY,
		"solo_enabled": not solo.disabled,
	}
	var passed: bool = facts["busy_profile"] and facts["solo_enabled"] and not app._identity_pending
	if arm == "unavailable":
		facts["provider_status"] = app.get_node("%ProfileStatus").text
		passed = (passed and identity == null and before == after
			and ticket_before.is_empty() and ticket_after.is_empty() and not action.disabled
			and facts["provider_status"].contains("protection is unavailable"))
		solo.pressed.emit()
		facts["solo_entered"] = app._solo != null
		passed = passed and facts["solo_entered"]
	else:
		passed = passed and identity != null and action.disabled and selected.status == Commit.COMMITTED
		if arm == "create":
			passed = (passed and before_receipt.status == Commit.MISSING and ticket_before.is_empty()
				and not ticket_after.is_empty() and facts["before_action"] == "Set up local identity"
				and facts["after_generation"] == facts["before_generation"] + 1)
		else:
			passed = (passed and before_receipt.status == Commit.COMMITTED and before == after
				and not ticket_before.is_empty() and ticket_before == ticket_after
				and facts["before_action"] == "Open local identity")
		if identity != null:
			var key := identity.signing_key()
			var public := CryptoKey.new()
			var digest := "WP23 normal profile identity witness".sha256_buffer()
			var crypto := Crypto.new()
			var signature := crypto.sign(HashingContext.HASH_SHA256, digest, key)
			facts["signed"] = (public.load_from_string(key.save_to_string(true), true) == OK
				and not signature.is_empty() and crypto.verify(HashingContext.HASH_SHA256, digest, signature, public))
			facts["signer"] = identity.signing_fingerprint()
			facts["certificate"] = identity.certificate_fingerprint().hex_encode()
			passed = passed and facts["signed"] and facts["after_action"] == "Local identity ready"
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			passed = (get_viewport().get_texture().get_image().save_png(args[1].path_join(arm + ".png")) == OK
				and passed)
	print("WP23_PLATFORM_PROFILE ", JSON.stringify({"arm": arm, "passed": passed, "facts": facts}))
	if passed:
		app.request_orderly_quit()
	else:
		get_tree().quit(1)
