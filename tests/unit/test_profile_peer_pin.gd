extends GutTest

var _local: CryptoKey
var _peer: CryptoKey
var _replacement: CryptoKey
var _local_id: String
var _peer_id: String
var _replacement_id: String


func before_all() -> void:
	var crypto := Crypto.new()
	_local = crypto.generate_rsa(2048)
	_peer = _as_public(crypto.generate_rsa(2048))
	_replacement = _as_public(crypto.generate_rsa(2048))
	_local_id = ProfileGrant.fingerprint(_local)
	_peer_id = ProfileGrant.fingerprint(_peer)
	_replacement_id = ProfileGrant.fingerprint(_replacement)


func test_public_pairing_reopens_only_for_the_selected_profiles_and_installations() -> void:
	var directory := DirAccess.create_temp("agip-profile-peer-pin")
	assert_not_null(directory)
	var root := directory.get_current_dir()
	assert_null(ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _peer_id))
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _peer_id, _replacement), ERR_INVALID_DATA)
	assert_eq(ProfilePeerPin.enroll(root, "bob", _local_id, "bob", _peer_id, _peer), ERR_INVALID_DATA)
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _local_id, _as_public(_local)), ERR_INVALID_DATA)
	assert_eq(ProfilePeerPin.enroll(root, "alice", _peer_id, "bob", _local_id, _local), ERR_INVALID_DATA)
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "../bob", _peer_id, _peer), ERR_INVALID_DATA)
	assert_eq(ProfilePeerPin.enroll("relative", "alice", _local_id, "bob", _peer_id, _peer), ERR_INVALID_DATA)
	assert_true(directory.get_files().is_empty())
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _peer_id, _peer), OK)
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _peer_id, _peer), OK)
	assert_eq(directory.get_files().size(), 1)
	var reopened := ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _peer_id)
	assert_not_null(reopened)
	if reopened != null:
		assert_true(reopened.is_public_only())
		assert_eq(ProfileGrant.fingerprint(reopened), _peer_id)
		assert_ne(reopened, ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _peer_id))
	assert_null(ProfilePeerPin.reopen(root, "other-alice", _local_id, "bob", _peer_id))
	assert_null(ProfilePeerPin.reopen(root, "alice", _replacement_id, "bob", _peer_id))
	assert_null(ProfilePeerPin.reopen(root, "alice", _local_id, "other-bob", _peer_id))
	assert_null(ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _replacement_id))
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _replacement_id, _replacement), OK)
	assert_eq(directory.get_files().size(), 2)
	assert_eq(ProfileGrant.fingerprint(ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _replacement_id)), _replacement_id)
	assert_eq(ProfileGrant.fingerprint(ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _peer_id)), _peer_id)


func test_pairing_rejects_a_partial_record_and_preserves_it_for_diagnosis() -> void:
	var directory := DirAccess.create_temp("agip-profile-peer-corruption")
	assert_not_null(directory)
	var root := directory.get_current_dir()
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _peer_id, _peer), OK)
	var paths := directory.get_files()
	assert_eq(paths.size(), 1)
	if paths.size() != 1:
		return
	var path := root.path_join(paths[0])
	var partial := FileAccess.get_file_as_bytes(path).slice(0, 32)
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(file)
	if file == null:
		return
	assert_true(file.store_buffer(partial))
	file.close()
	assert_null(ProfilePeerPin.reopen(root, "alice", _local_id, "bob", _peer_id))
	assert_eq(ProfilePeerPin.enroll(root, "alice", _local_id, "bob", _peer_id, _peer), ERR_FILE_CORRUPT)
	assert_eq(FileAccess.get_file_as_bytes(path), partial)
	assert_eq(directory.get_files().size(), 1)


static func _as_public(key: CryptoKey) -> CryptoKey:
	var public := CryptoKey.new()
	return public if public.load_from_string(key.save_to_string(true), true) == OK else null
