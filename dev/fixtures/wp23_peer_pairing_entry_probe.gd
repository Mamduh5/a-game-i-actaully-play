extends Node
## Publish and verify public cards through the normal Windows profile shell.

const SHELL := preload("res://src/app/main.tscn")


func _ready() -> void:
	_exercise.call_deferred()


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 4 or args[0] not in ["publish", "pair", "reopen"]
			or not ProfileStore.valid_identity(args[1]) or not DirAccess.dir_exists_absolute(args[2])):
		get_tree().quit(2)
		return
	var arm := args[0]
	var app := SHELL.instantiate()
	get_tree().root.add_child(app)
	app.get_node("%ProfileName").text = args[1]
	app.get_node("%OpenProfile").pressed.emit()
	app.get_node("%PrepareIdentity").pressed.emit()
	var deadline := Time.get_ticks_msec() + 18000
	while app._identity_pending and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var identity: ProfileLocalIdentity = app._local_identity
	if identity == null:
		get_tree().quit(2)
		return
	app.get_node("%OpenPeerSetup").pressed.emit()
	var card := ProfilePeerPairing.public_card(identity)
	var profile: ProfileStore = app._profile
	var setup: PanelContainer = app.get_node("PeerSetup")
	var own_fingerprint: LineEdit = app.get_node("%OwnPairingFingerprint")
	var passed := setup.visible and own_fingerprint.text == card.sha256_text()
	var facts := {"profile": profile.identity(), "card_fingerprint": own_fingerprint.text,
		"generation": profile.checkpoint().get("generation", -1)}
	if arm == "publish":
		var output := FileAccess.open(args[2].path_join(args[1] + ".card"), FileAccess.WRITE)
		passed = passed and output != null and facts["generation"] == 1
		if output != null:
			output.store_string(card)
			output.close()
	else:
		var expected := args[3]
		var before := profile.checkpoint()
		var peer_fingerprint: LineEdit = app.get_node("%PeerFingerprint")
		var peer_card: LineEdit = app.get_node("%PeerCard")
		if arm == "pair":
			peer_card.text = FileAccess.get_file_as_string(args[2].path_join(args[1] + ".incoming"))
			peer_fingerprint.text = "0".repeat(64)
			app.get_node("%ConfirmPairing").pressed.emit()
			facts["unconfirmed_preserved"] = profile.checkpoint() == before
			passed = passed and facts["unconfirmed_preserved"] and facts["generation"] == 1
		peer_fingerprint.text = expected
		app.get_node("%ConfirmPairing").pressed.emit()
		var peer := ProfilePeerPairing.reopen(profile, identity, expected)
		var status: Label = app.get_node("%PairingStatus")
		passed = passed and peer != null
		facts["generation"] = profile.checkpoint().get("generation", -1)
		facts["status"] = status.text
		passed = passed and facts["generation"] == 2 and (arm == "pair" or profile.checkpoint() == before)
		if peer != null:
			facts["peer"] = peer.peer_profile
			facts["peer_signer"] = peer.peer_signer
			facts["peer_certificate"] = peer.host_pin.issuer.hex_encode()
			facts["peer_card_fingerprint"] = peer.card_fingerprint
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			passed = (get_viewport().get_texture().get_image().save_png(args[2].path_join(args[1] + ".png")) == OK
				and passed)
	print("WP23_PROFILE_PAIRING ", JSON.stringify({"arm": arm, "passed": passed, "facts": facts}))
	if passed:
		app.request_orderly_quit()
	else:
		get_tree().quit(1)
