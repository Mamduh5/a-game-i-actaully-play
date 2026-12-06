extends GutTest

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const RUN := &"shared-reward-test"
const EXACT := 9007199254740993
const RELIABLE := NativeSessionFrame.Kind.RELIABLE


func test_reward_receipt_retains_exact_fields_and_keeps_other_intents_compatible() -> void:
	var intent := RunIntent.choose_reward(RUN, EXACT, &"overworld", &"guest", 12, EXACT + 1, EXACT + 2, &"P08")
	var receipt := intent.receipt()
	assert_eq(receipt["reward"], [EXACT + 2, &"P08"])
	var restored := RunIntent.from_receipt(RUN, EXACT, 12, bytes_to_var(var_to_bytes(receipt)))
	assert_not_null(restored)
	if restored == null:
		return
	assert_eq(restored.sequence, EXACT + 1)
	assert_true(restored.matches_payload(intent))
	assert_true(restored.copy().matches_payload(intent))
	restored.reward_option = &"P16"
	assert_false(restored.matches_payload(intent))
	receipt["action"] = PlayerCommand.MANUAL
	assert_null(RunIntent.from_receipt(RUN, EXACT, 12, receipt))
	receipt["action"] = RunIntent.CHOOSE_REWARD
	receipt["reliable"] = false
	assert_null(RunIntent.from_receipt(RUN, EXACT, 12, receipt))
	receipt["reliable"] = true
	receipt["reward"] = [float(EXACT + 2), &"P08"]
	assert_null(RunIntent.from_receipt(RUN, EXACT, 12, receipt))


func test_wire_scopes_reliable_choices_and_results_to_exact_run_and_epoch() -> void:
	var choice := _frame(SharedRewardWire.choice(RUN, EXACT, EXACT + 1, &"P08"))
	var packet := SharedRewardWire.read(choice, SharedRewardWire.Stage.CHOICE, RUN, EXACT)
	assert_not_null(packet)
	if packet == null:
		return
	assert_eq(packet.ordinal, EXACT + 1)
	assert_eq(packet.read_choice(), &"P08")
	assert_null(SharedRewardWire.read(choice, SharedRewardWire.Stage.CHOICE, &"different-run", EXACT))
	assert_null(SharedRewardWire.read(choice, SharedRewardWire.Stage.CHOICE, RUN, EXACT - 1))
	assert_null(SharedRewardWire.read(choice, SharedRewardWire.Stage.OFFER, RUN, EXACT))
	choice.kind = NativeSessionFrame.Kind.SEQUENCED
	assert_null(SharedRewardWire.read(choice, SharedRewardWire.Stage.CHOICE, RUN, EXACT))
	assert_true(SharedRewardWire.choice(RUN, EXACT, 0, &"P08").is_empty())
	assert_true(SharedRewardWire.choice(RUN, EXACT, 1, &"bad choice").is_empty())
	var outcome := {"reward": EXACT + 1, "choice": &"", "selection": RunRewardQueue.Selection.COMPENSATED,
		"request_sequence": EXACT + 2}
	var response := _frame(SharedRewardWire.result(RUN, EXACT, outcome))
	packet = SharedRewardWire.read(response, SharedRewardWire.Stage.RESULT, RUN, EXACT)
	assert_not_null(packet)
	if packet != null:
		assert_eq(packet.read_result(), outcome)


func test_storage_wait_carries_only_the_bound_run_and_exact_recipient_amount() -> void:
	var amount := Quantity.from_count(EXACT)
	var envelope := _frame(SharedStorageWait.pack(RUN, EXACT, RunAuthority.MAX_TICK, amount))
	var packet := ReplicationMessage.read(envelope)
	assert_not_null(packet)
	if packet == null:
		return
	assert_eq(packet.kind, ReplicationMessage.Kind.RUN_STORAGE_WAIT)
	var notice := SharedStorageWait.read(packet.body, RUN)
	assert_not_null(notice)
	if notice == null:
		return
	assert_eq(notice.epoch, EXACT)
	assert_eq(notice.tick, RunAuthority.MAX_TICK)
	assert_eq(notice.pending.native_at_scale(0), EXACT)
	assert_null(SharedStorageWait.read(packet.body, &"wrong-run"))
	assert_null(SharedStorageWait.read(packet.body.slice(0, SharedStorageWait.HEADER), RUN))
	var extended := packet.body.duplicate()
	extended.append(0)
	assert_null(SharedStorageWait.read(extended, RUN))
	envelope.kind = NativeSessionFrame.Kind.SEQUENCED
	assert_null(ReplicationMessage.read(envelope))
	assert_true(SharedStorageWait.pack(RUN, 1, RunAuthority.MAX_TICK + 1, amount).is_empty())
	assert_true(SharedStorageWait.pack(RUN, 1, 0, Quantity.from_count(-1)).is_empty())
	assert_true(SharedStorageWait.pack(RUN, 1, 0, Quantity.from_count(1, 1)).is_empty())
	var empty := ReplicationMessage.read(_frame(SharedStorageWait.pack(RUN, 1, 0, Quantity.from_count(0))))
	assert_eq(SharedStorageWait.read(empty.body, RUN).pending.sign_value, 0)


func test_guest_offer_preserves_order_and_bounds_disclosed_options() -> void:
	var catalog := ROSTER.compile()
	var offer := RunRewardQueue.Offer.new()
	offer.ordinal = EXACT
	offer.earned_at = EXACT - 1
	offer.kind = RunRewardQueue.Kind.POWER
	offer.options = {&"P08": 2, &"P01": 3, &"P16": 1}
	var frame := _frame(SharedRewardWire.offer(RUN, 1, offer))
	var packet := SharedRewardWire.read(frame, SharedRewardWire.Stage.OFFER, RUN, 1)
	assert_not_null(packet)
	if packet == null:
		return
	var decoded := packet.read_offer(catalog)
	assert_not_null(decoded)
	if decoded != null:
		assert_eq(decoded.ordinal, offer.ordinal)
		assert_eq(decoded.earned_at, offer.earned_at)
		assert_eq(decoded.options, offer.options)
		assert_eq(decoded.options.keys(), offer.options.keys())
	packet.body = '["1",0,"","",[["P08",1],["P08",2]]]'.to_utf8_buffer()
	assert_null(packet.read_offer(catalog))
	packet.body = '["1",1,"","",[["overflow.damage",5]]]'.to_utf8_buffer()
	assert_null(packet.read_offer(catalog))
	packet.body = '["1",2,"","",[["utility.trade_shard",1]]]'.to_utf8_buffer()
	var utility := packet.read_offer(catalog)
	assert_not_null(utility)
	if utility != null:
		assert_eq(utility.kind, RunRewardQueue.Kind.UTILITY)


static func _frame(payload: PackedByteArray) -> NativeSessionFrame:
	return NativeSessionFrame.read(NativeSessionFrame.pack(RELIABLE, 1, 1, payload), NativeSessionFrame.channel(RELIABLE))
