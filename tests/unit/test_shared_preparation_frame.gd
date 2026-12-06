extends GutTest

const ROSTER := preload("res://src/catalog/starter_roster.tres")


func _build(catalog: DefinitionCatalog) -> RunPreparation:
	var slots: Array[StringName] = [&"P02", &"P04", &"", &"", &"", &"", &"", &"", &"", &""]
	return RunPreparation.select(catalog, &"H03", &"W02", [&"R05", &""], slots, {&"R05": true},
		{&"base_damage": 500, &"movement": 250})


func test_preparation_and_acknowledgement_preserve_the_exact_frozen_choices() -> void:
	var catalog := ROSTER.compile()
	var source := _build(catalog)
	var binding := "original shared room and guest".sha256_buffer()
	var body := SharedPreparationFrame.offer(source, binding)
	var restored := SharedPreparationFrame.read_offer(body, binding, catalog)
	assert_not_null(restored)
	assert_eq(restored.checkpoint(), source.checkpoint())
	assert_eq(restored.eligible_powers(), source.eligible_powers())
	var ack := SharedPreparationFrame.acknowledgement(body, binding)
	assert_eq(ack.size(), SharedPreparationFrame.HEADER_SIZE + SharedPreparationFrame.DIGEST_SIZE)
	assert_null(SharedPreparationFrame.read_offer(ack, binding, catalog))
	var different := RunPreparation.select(catalog, &"H03", &"W02", source.runes(), source.candidates(),
		{&"R05": true}, {&"base_damage": 750})
	assert_ne(ack, SharedPreparationFrame.acknowledgement(SharedPreparationFrame.offer(different, binding), binding))


func test_preparation_is_bounded_and_bound_to_the_original_room() -> void:
	var catalog := ROSTER.compile()
	var binding := "original room".sha256_buffer()
	var different := "replacement room".sha256_buffer()
	var body := SharedPreparationFrame.offer(_build(catalog), binding)
	assert_null(SharedPreparationFrame.read_offer(body, different, catalog))
	assert_true(SharedPreparationFrame.acknowledgement(body, different).is_empty())
	assert_null(SharedPreparationFrame.read_offer(body.slice(0, -1), binding, catalog))
	var large := body.duplicate()
	large.resize(ReplicationMessage.MAX_BODY + 1)
	assert_null(SharedPreparationFrame.read_offer(large, binding, catalog))
	assert_true(SharedPreparationFrame.offer(_build(catalog), PackedByteArray()).is_empty())


func test_preparation_rechecks_catalog_slots_and_permanent_stat_bounds() -> void:
	var catalog := ROSTER.compile()
	var binding := "shared room".sha256_buffer()
	var body := SharedPreparationFrame.offer(_build(catalog), binding)
	var prefix := body.slice(0, SharedPreparationFrame.HEADER_SIZE)
	var fields: Array = JSON.parse_string(body.slice(SharedPreparationFrame.HEADER_SIZE).get_string_from_utf8())
	fields[2] = ["R05", "R05"]
	assert_null(SharedPreparationFrame.read_offer(prefix + JSON.stringify(fields).to_utf8_buffer(), binding, catalog))
	fields[2] = ["R05", ""]
	fields[4] = []
	assert_null(SharedPreparationFrame.read_offer(prefix + JSON.stringify(fields).to_utf8_buffer(), binding, catalog))
	fields[4] = ["R05", "unknown"]
	assert_null(SharedPreparationFrame.read_offer(prefix + JSON.stringify(fields).to_utf8_buffer(), binding, catalog))
	fields[4] = ["R05"]
	fields[5][0] = RunPreparation.UPGRADE_CAP_BASIS_POINTS + 1
	assert_null(SharedPreparationFrame.read_offer(prefix + JSON.stringify(fields).to_utf8_buffer(), binding, catalog))
