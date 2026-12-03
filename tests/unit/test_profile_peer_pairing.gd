extends GutTest


func test_explicit_pairing_reopens_both_pins_and_retains_the_original_peer_after_a_change() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-peer-pairing")
	var profile := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(profile.open("alice", root), ProfileStore.OpenResult.OPENED)
	var wrapping := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var alice := _identity("alice")
	var bob := _identity("bob")
	assert_eq(_select(profile, alice, wrapping), ProfileStore.CommitResult.COMMITTED)
	var card := ProfilePeerPairing.public_card(bob)
	assert_false(card.contains("PRIVATE KEY"))
	assert_true(card.contains("PUBLIC KEY") and card.contains("CERTIFICATE"))
	var fingerprint := card.sha256_text()
	assert_null(ProfilePeerPairing.enroll(profile, alice, card.replace('"bob"', '"eve"'), fingerprint))
	assert_null(ProfilePeerPairing.enroll(profile, _identity("alice"), card, fingerprint))
	assert_null(ProfilePeerPairing.reopen(profile, alice, fingerprint))
	assert_eq(profile.checkpoint().generation, 1)
	var paired := ProfilePeerPairing.enroll(profile, alice, card, fingerprint)
	_assert_pair(paired, bob, fingerprint)
	assert_eq(profile.checkpoint().generation, 2)
	_assert_pair(ProfilePeerPairing.enroll(profile, alice, card, fingerprint), bob, fingerprint)
	assert_eq(profile.checkpoint().generation, 2)
	assert_true(profile.close())
	assert_eq(profile.open("alice", root), ProfileStore.OpenResult.OPENED)
	var reopened := ProfileIdentityFile.reopen_selected(profile, profile.open_directory(), wrapping)
	_assert_pair(ProfilePeerPairing.reopen(profile, reopened, fingerprint), bob, fingerprint)
	var changed := _identity("bob")
	var changed_card := ProfilePeerPairing.public_card(changed)
	assert_null(ProfilePeerPairing.enroll(profile, reopened, changed_card, fingerprint))
	_assert_pair(ProfilePeerPairing.enroll(profile, reopened, changed_card, changed_card.sha256_text()),
		changed, changed_card.sha256_text())
	_assert_pair(ProfilePeerPairing.reopen(profile, reopened, fingerprint), bob, fingerprint)
	assert_eq(profile.checkpoint().generation, 3)
	assert_true(profile.close())
	wrapping.fill(0)


func test_a_partial_pin_install_never_becomes_a_selected_peer() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-partial-peer-pairing")
	var profile := ProfileStore.new()
	assert_eq(profile.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var wrapping := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var alice := _identity("alice")
	var bob := _identity("bob")
	assert_eq(_select(profile, alice, wrapping), ProfileStore.CommitResult.COMMITTED)
	var card := ProfilePeerPairing.public_card(bob)
	var fingerprint := card.sha256_text()
	var directory := profile.open_directory()
	var host_path := NativeHostPin._path(directory, bob.paired_name(), bob.certificate_fingerprint())
	assert_eq(DirAccess.make_dir_absolute(host_path), OK)
	assert_null(ProfilePeerPairing.enroll(profile, alice, card, fingerprint))
	assert_null(ProfilePeerPairing.reopen(profile, alice, fingerprint))
	assert_eq(profile.checkpoint().generation, 1)
	assert_not_null(ProfilePeerPin.reopen(directory, "alice", alice.signing_fingerprint(), "bob", bob.signing_fingerprint()))
	assert_eq(DirAccess.remove_absolute(host_path), OK)
	_assert_pair(ProfilePeerPairing.enroll(profile, alice, card, fingerprint), bob, fingerprint)
	assert_eq(DirAccess.remove_absolute(host_path), OK)
	assert_null(ProfilePeerPairing.reopen(profile, alice, fingerprint))
	assert_null(ProfilePeerPairing.enroll(profile, alice, card, fingerprint))
	assert_eq(profile.checkpoint().generation, 2)
	assert_true(profile.close())
	wrapping.fill(0)


func _assert_pair(pair: ProfilePeerPairing, peer: ProfileLocalIdentity, fingerprint: String) -> void:
	assert_not_null(pair)
	if pair == null:
		return
	assert_eq(pair.peer_profile, peer.profile_id())
	assert_eq(pair.peer_signer, peer.signing_fingerprint())
	assert_true(pair.public_key.is_public_only())
	assert_eq(pair.public_key.save_to_string(true), peer.signing_public_pem())
	assert_eq(pair.host_pin.name, peer.paired_name())
	assert_eq(pair.host_pin.issuer, peer.certificate_fingerprint())
	assert_eq(pair.card_fingerprint, fingerprint)


static func _identity(id: String) -> ProfileLocalIdentity:
	var now := int(Time.get_unix_time_from_system())
	return ProfileLocalIdentity.generate(id, now - 60, now + 86400)


static func _select(profile: ProfileStore, identity: ProfileLocalIdentity, wrapping: PackedByteArray) -> int:
	return ProfileIdentityFile.select_for_profile(profile, profile.open_directory(), identity.seal(wrapping), wrapping,
		identity.signing_fingerprint(), identity.certificate_fingerprint()).status
