extends GutTest

const INITIAL := NativeJoinChallenge.Purpose.INITIAL
const RECLAIM := NativeJoinChallenge.Purpose.RECLAIM

var _host := "fixture-host".sha256_buffer()
var _run := "fixture-run".sha256_buffer()
var _key: CryptoKey
var _public_key: CryptoKey
var _admission: NativeAdmission


func before_all() -> void:
	_key = Crypto.new().generate_rsa(2048)
	_public_key = CryptoKey.new()
	assert_eq(_public_key.load_from_string(_key.save_to_string(true), true), OK)


func before_each() -> void:
	_admission = NativeAdmission.new(_host, _run, 2)


func test_admission_keeps_its_original_host_and_run_context() -> void:
	var host := _host.duplicate()
	var run_id := _run.duplicate()
	var owner := NativeAdmission.new(host, run_id, 2)
	host[0] = host[0] ^ 255
	run_id[0] = run_id[0] ^ 255
	var token := owner.offer(1, _public_key, 0, 20)
	var challenge := owner.begin(10, 2, 1, INITIAL, token, 1, 10)
	assert_eq(challenge.size(), NativeJoinChallenge.SIZE)
	if challenge.size() != NativeJoinChallenge.SIZE:
		return
	assert_eq(challenge.slice(NativeJoinChallenge.HOST_OFFSET, NativeJoinChallenge.RUN_OFFSET), _host)
	assert_eq(challenge.slice(NativeJoinChallenge.RUN_OFFSET, NativeJoinChallenge.GUEST_OFFSET), _run)
	assert_not_null(owner.complete(10, _sign(challenge, INITIAL), 2))
	assert_true(owner.owns(10, 2, 1))


func test_invite_is_single_use_and_requires_current_key_proof_before_admission() -> void:
	var token := _admission.offer(1, _public_key, 0, 20)
	assert_eq(token.size(), 32)
	assert_true(_admission.begin(10, 1, 1, INITIAL, token, 1, 5).is_empty())
	assert_true(_admission.begin(10, 2, 2, INITIAL, token, 1, 5).is_empty())
	assert_true(_admission.begin(10, 2, 1, INITIAL, token, 20, 21).is_empty())
	var first := _admission.begin(10, 2, 1, INITIAL, token, 1, 5)
	assert_false(_admission.owns(10, 2, 1))
	assert_null(_admission.complete(10, _sign(first, INITIAL), 5))
	var second := _admission.begin(11, 2, 1, INITIAL, token, 5, 10)
	assert_null(_admission.complete(11, _sign(first, INITIAL), 6))
	var third := _admission.begin(12, 2, 1, INITIAL, token, 7, 10)
	var competing := _admission.begin(13, 2, 1, INITIAL, token, 7, 10)
	assert_ne(second, third)
	assert_not_null(_admission.complete(12, _sign(third, INITIAL), 8))
	assert_true(_admission.owns(12, 2, 1))
	assert_false(_admission.owns(12, 1, 1))
	assert_null(_admission.complete(13, _sign(competing, INITIAL), 8))
	assert_true(_admission.begin(14, 2, 1, INITIAL, token, 8, 10).is_empty())
	_admission.seal_new_seats()
	assert_true(_admission.offer(2, _public_key, 8, 10).is_empty())


func test_reclaim_rotates_fences_and_retries_a_lost_acceptance_through_fresh_proof() -> void:
	var token := _admission.offer(1, _public_key, 0, 30)
	var first := _admission.begin(10, 2, 1, INITIAL, token, 1, 10)
	var initialized := _admission.complete(10, _sign(first, INITIAL), 2)
	assert_not_null(initialized)
	assert_true(_admission.begin(11, 2, 1, RECLAIM, initialized.credential, 3, 13).is_empty())
	_admission.seal_new_seats()
	_admission.drop_connection(10)
	assert_null(_admission.controller_public_key(10, 2, 1))
	var reclaim := _admission.begin(11, 2, 1, RECLAIM, initialized.credential, 4, 14)
	var lost := _admission.complete(11, _sign(reclaim, RECLAIM), 5)
	assert_not_null(lost)
	assert_ne(lost.credential, initialized.credential)
	assert_true(_admission.owns(11, 2, 1))
	var retry := _admission.begin(12, 2, 1, RECLAIM, initialized.credential, 6, 16)
	var competing := _admission.begin(13, 2, 1, RECLAIM, initialized.credential, 6, 16)
	assert_ne(retry, reclaim)
	var replaced := _admission.complete(12, _sign(retry, RECLAIM), 7)
	assert_not_null(replaced)
	assert_eq(replaced.replaced_controller, 11)
	assert_false(_admission.owns(11, 2, 1))
	assert_null(_admission.controller_public_key(11, 2, 1))
	assert_null(_admission.controller_public_key(12, 1, 1))
	assert_null(_admission.controller_public_key(12, 2, 2))
	assert_eq(NativeJoinChallenge.key_fingerprint(_admission.controller_public_key(12, 2, 1)),
		NativeJoinChallenge.key_fingerprint(_public_key))
	assert_null(_admission.complete(13, _sign(competing, RECLAIM), 7))
	assert_true(_admission.acknowledge(12, 2))
	_admission.drop_connection(11)
	assert_true(_admission.owns(12, 2, 1))
	_admission.drop_connection(12)
	assert_true(_admission.begin(14, 2, 1, RECLAIM, initialized.credential, 8, 18).is_empty())
	assert_true(_admission.begin(14, 2, 1, RECLAIM, lost.credential, 8, 18).is_empty())
	var next := _admission.begin(14, 2, 1, RECLAIM, replaced.credential, 8, 18)
	assert_not_null(_admission.complete(14, _sign(next, RECLAIM), 9))


func test_parked_guest_verifier_keeps_the_original_retry_after_lost_acceptance() -> void:
	var token := _admission.offer(1, _public_key, 0, 30)
	assert_true(_admission.parked_guest_verifier(1).is_empty())
	var challenge := _admission.begin(10, 2, 1, INITIAL, token, 1, 10)
	var initial := _admission.complete(10, _sign(challenge, INITIAL), 2)
	assert_not_null(initial)
	if initial == null:
		return
	assert_true(_admission.acknowledge(10, 2))
	assert_true(_admission.parked_guest_verifier(1).is_empty())
	_admission.drop_connection(10)
	var reclaim := _admission.begin(11, 2, 1, RECLAIM, initial.credential, 3, 13)
	assert_true(_admission.parked_guest_verifier(1).is_empty())
	var unconfirmed := _admission.complete(11, _sign(reclaim, RECLAIM), 4)
	assert_not_null(unconfirmed)
	if unconfirmed == null:
		return
	_admission.drop_connection(11)
	var image := _admission.parked_guest_verifier(1)
	var guest := NativeJoinChallenge.key_fingerprint(_public_key)
	assert_true(NativeAdmission.matches_parked_guest_verifier(image, _host, _run, 2, 1, guest))
	assert_false(NativeAdmission.matches_parked_guest_verifier(image, _run, _run, 2, 1, guest))
	assert_false(NativeAdmission.matches_parked_guest_verifier(image, _host, _host, 2, 1, guest))
	assert_false(NativeAdmission.matches_parked_guest_verifier(image, _host, _run, 3, 1, guest))
	assert_false(NativeAdmission.matches_parked_guest_verifier(image, _host, _run, 2, 2, guest))
	assert_false(NativeAdmission.matches_parked_guest_verifier(image, _host, _run, 2, 1, _run))
	var fields := NativeAdmission.read_parked_guest_verifier(image)
	assert_eq(fields.size(), 9)
	if fields.size() != 9:
		return
	assert_eq(fields[7], NativeAdmission._hash(unconfirmed.credential))
	assert_eq(fields[8], NativeAdmission._hash(initial.credential))
	var changed := fields.duplicate()
	changed[8] = changed[7]
	assert_true(NativeAdmission.read_parked_guest_verifier(var_to_bytes(changed)).is_empty())
	var retry := _admission.begin(12, 2, 1, RECLAIM, initial.credential, 5, 15)
	var confirmed := _admission.complete(12, _sign(retry, RECLAIM), 6)
	assert_not_null(confirmed)
	if confirmed == null:
		return
	assert_true(_admission.acknowledge(12, 2))
	_admission.drop_connection(12)
	var after := NativeAdmission.read_parked_guest_verifier(_admission.parked_guest_verifier(1))
	assert_eq(after.size(), 9)
	if after.size() == 9:
		assert_eq(after[7], NativeAdmission._hash(confirmed.credential))
		assert_true(after[8].is_empty())


func test_reclaim_waits_for_durable_custody_before_changing_the_original_seat() -> void:
	var calls: Array[bool] = []
	var refuse := func() -> bool:
		calls.append(false)
		return false
	var token := _admission.offer(1, _public_key, 0, 30)
	var challenge := _admission.begin(10, 2, 1, INITIAL, token, 1, 10)
	var admitted := _admission.complete(10, _sign(challenge, INITIAL), 2, refuse)
	assert_not_null(admitted)
	if admitted == null:
		return
	assert_true(_admission.acknowledge(10, 2))
	_admission.drop_connection(10)
	var parked := _admission.parked_guest_verifier(1)
	assert_false(parked.is_empty())
	var invalid := _admission.begin(11, 2, 1, RECLAIM, admitted.credential, 3, 13)
	assert_false(invalid.is_empty())
	assert_null(_admission.complete(11, PackedByteArray(), 4, refuse))
	assert_eq(calls.size(), 0)
	var refused := _admission.begin(12, 2, 1, RECLAIM, admitted.credential, 5, 15)
	assert_null(_admission.complete(12, _sign(refused, RECLAIM), 6, refuse))
	assert_eq(calls, [false])
	assert_false(_admission.owns(12, 2, 1))
	assert_eq(_admission.parked_guest_verifier(1), parked)
	var confirm := func() -> bool:
		calls.append(true)
		return not _admission.owns(13, 2, 1) and _admission.parked_guest_verifier(1) == parked
	var retry := _admission.begin(13, 2, 1, RECLAIM, admitted.credential, 7, 17)
	var returned := _admission.complete(13, _sign(retry, RECLAIM), 8, confirm)
	assert_not_null(returned)
	assert_true(_admission.owns(13, 2, 1))
	assert_eq(calls, [false, true])


func test_new_admission_owner_reopens_only_the_paired_parked_seat() -> void:
	var invite := _admission.offer(1, _public_key, 0, 30)
	var initial := _admission.begin(10, 2, 1, INITIAL, invite, 1, 10)
	var admitted := _admission.complete(10, _sign(initial, INITIAL), 2)
	assert_not_null(admitted)
	if admitted == null:
		return
	assert_true(_admission.acknowledge(10, 2))
	_admission.drop_connection(10)
	var first := _admission.begin(11, 2, 1, RECLAIM, admitted.credential, 3, 13)
	var unconfirmed := _admission.complete(11, _sign(first, RECLAIM), 4)
	assert_not_null(unconfirmed)
	if unconfirmed == null:
		return
	_admission.drop_connection(11)
	var parked := _admission.parked_guest_verifier(1)
	assert_null(NativeAdmission.reopen_parked_guest(parked, _host, _run, 3, 1, _public_key))
	assert_null(NativeAdmission.reopen_parked_guest(parked, _host, _run, 2, 1, _key))
	var reopened := NativeAdmission.reopen_parked_guest(parked, _host, _run, 2, 1, _public_key)
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.parked_guest_verifier(1), parked)
	assert_true(reopened.offer(2, _public_key, 0, 30).is_empty())
	var current := reopened.begin(1, 2, 1, RECLAIM, unconfirmed.credential, 1, 10)
	assert_false(current.is_empty())
	reopened.drop_connection(1)
	var retry := reopened.begin(2, 2, 1, RECLAIM, admitted.credential, 2, 10)
	assert_ne(retry, first)
	assert_null(reopened.complete(2, _sign(first, RECLAIM), 3))
	var fresh := reopened.begin(3, 2, 1, RECLAIM, admitted.credential, 3, 10)
	var current_admission := reopened.complete(3, _sign(fresh, RECLAIM), 4)
	assert_not_null(current_admission)
	if current_admission == null:
		return
	assert_false(reopened.advance_recovery_generation(3, 1, 3))
	assert_true(reopened.acknowledge(3, 2))
	assert_false(reopened.advance_recovery_generation(3, 1, 4))
	assert_true(reopened.advance_recovery_generation(3, 1, 3))
	assert_false(reopened.owns(3, 2, 1))
	assert_true(reopened.owns(3, 3, 1))
	reopened.drop_connection(3)
	assert_true(reopened.begin(4, 2, 1, RECLAIM, admitted.credential, 5, 15).is_empty())
	assert_true(reopened.begin(5, 3, 1, RECLAIM, admitted.credential, 5, 15).is_empty())
	assert_false(reopened.begin(6, 3, 1, RECLAIM, current_admission.credential, 5, 15).is_empty())


func _sign(challenge: PackedByteArray, purpose: NativeJoinChallenge.Purpose) -> PackedByteArray:
	var attempt := challenge.decode_s64(NativeJoinChallenge.ATTEMPT_OFFSET)
	return NativeJoinChallenge.sign_challenge(challenge, purpose, 2, attempt, _host, _run, _key)
