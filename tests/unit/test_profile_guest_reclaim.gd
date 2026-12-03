extends GutTest

class RefusingStore extends ProfileStore:
	var refuse := false

	func _commit_io() -> bool:
		return false if refuse else super._commit_io()

class ControlledProtection extends RefCounted:
	signal paused
	signal resume
	var hold := false

	func protect(bytes: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
		if hold:
			paused.emit()
			await resume
		var wrapped := context.duplicate()
		wrapped.append_array(bytes)
		return wrapped

	func unprotect(wrapped: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
		return wrapped.slice(context.size()) if wrapped.slice(0, context.size()) == context else PackedByteArray()


func test_windows_reclaim_custody_preserves_original_on_failed_rotation_and_cold_reopens() -> void:
	if not ProfileWindowsProtection.available():
		pending("Requires the inbox Windows protection provider.")
		return
	var scratch := DirAccess.create_temp("agip-guest-reclaim")
	var profile := RefusingStore.new()
	var root := scratch.get_current_dir()
	assert_eq(profile.open("guest", root), ProfileStore.OpenResult.OPENED)
	var provider := ProfileWindowsProtection.new(get_tree())
	var host := "paired host".sha256_buffer()
	var run := "original run".sha256_buffer()
	var signer := "guest signer".sha256_text()
	var owner := ProfileGuestReclaim.bind(profile, signer, host, run, 1, provider.protect, provider.unprotect)
	var first := Crypto.new().generate_random_bytes(NativeJoinChallenge.DIGEST_SIZE)
	var next := Crypto.new().generate_random_bytes(NativeJoinChallenge.DIGEST_SIZE)
	assert_true(await owner.retain(1, first))
	assert_true(await owner.retain(1, first))
	assert_eq(profile.checkpoint().generation, 1)
	var saved := profile.verified_frontier(owner._record)
	assert_false(saved.get("image") == first)
	profile.refuse = true
	assert_false(await owner.retain(1, next))
	assert_eq(profile.verified_frontier(owner._record), saved)
	_assert_token(await owner.reopen(), 1, first)
	profile.refuse = false
	assert_true(await owner.retain(2, next))
	assert_false(await owner.retain(1, first))
	assert_eq(profile.checkpoint().generation, 2)
	assert_true(profile.close())
	assert_eq(profile.open("guest", root), ProfileStore.OpenResult.OPENED)
	assert_null(await owner.reopen())
	var cold := ProfileGuestReclaim.bind(profile, signer, host, run, 1, provider.protect, provider.unprotect)
	_assert_token(await cold.reopen(), 2, next)
	var other_host := ProfileGuestReclaim.bind(profile, signer, "rival host".sha256_buffer(), run, 1,
		provider.protect, provider.unprotect)
	var other_seat := ProfileGuestReclaim.bind(profile, signer, host, run, 2, provider.protect, provider.unprotect)
	assert_null(await other_host.reopen())
	assert_null(await other_seat.reopen())
	assert_true(profile.close())
	first.fill(0)
	next.fill(0)


func test_in_flight_reclaim_write_cannot_cross_a_reopened_profile_connection() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-reclaim-connection-change")
	var profile := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(profile.open("guest", root), ProfileStore.OpenResult.OPENED)
	var protection := ControlledProtection.new()
	var signer := "guest signer".sha256_text()
	var host := "paired host".sha256_buffer()
	var run := "original run".sha256_buffer()
	var owner := ProfileGuestReclaim.bind(profile, signer, host, run, 1, protection.protect, protection.unprotect)
	var old := "first credential".sha256_buffer()
	var replacement := "new credential".sha256_buffer()
	assert_true(await owner.retain(1, old))
	protection.hold = true
	var finished: Array[bool] = []
	_attempt_retain.call_deferred(owner, replacement, finished)
	await protection.paused
	await get_tree().process_frame
	assert_true(profile.close())
	assert_eq(profile.open("guest", root), ProfileStore.OpenResult.OPENED)
	protection.resume.emit()
	await get_tree().process_frame
	assert_eq(finished, [false])
	var reopened := ProfileGuestReclaim.bind(profile, signer, host, run, 1, protection.protect, protection.unprotect)
	_assert_token(await reopened.reopen(), 1, old)
	assert_eq(profile.checkpoint().generation, 1)
	assert_true(profile.close())


func _assert_token(token: ProfileGuestReclaim.Token, generation: int, bytes: PackedByteArray) -> void:
	assert_not_null(token)
	if token != null:
		assert_eq(token.generation, generation)
		assert_true(token.bytes == bytes)
		token.bytes.fill(0)


func _attempt_retain(owner: ProfileGuestReclaim, proposed: PackedByteArray, finished: Array[bool]) -> void:
	finished.append(await owner.retain(2, proposed))
