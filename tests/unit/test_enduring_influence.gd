extends GutTest

const TARGET := &"durable"


func test_original_fractional_bleed_lifetime_survives_refresh_and_restarts_after_consumption() -> void:
	var ledger := CombatBleedLedger.create(TARGET, 1)
	var first := CombatInstant.at_contact(1, RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5))
	var application := CombatBleedLedger.Application.new()
	application.duration = 180
	application.period = 60
	application.capacity = 1
	application.offense = CombatAction.Component.new()
	application.offense.base = Quantity.from_count(3)
	var hit := _bleed(&"player", first, 1)
	assert_true(ledger.apply(hit, first, application))
	var other := _bleed(&"guest", CombatInstant.at_tick(2), 1)
	assert_true(ledger.apply(other, other.origin.committed_at, application))
	var refresh := _bleed(&"player", first.after_ticks(60), 2)
	assert_true(ledger.apply(refresh, refresh.origin.committed_at, application))

	var boundary := first.after_ticks(StarterEncounter.ENDURING_TICKS)
	var began := ledger.weapon_bleed_since(&"player", boundary)
	assert_not_null(began)
	assert_null(ledger.weapon_bleed_since(&"guest", boundary))
	assert_eq(CombatInstant.at_tick(boundary.tick).completed_ticks_since(began), StarterEncounter.ENDURING_TICKS - 1)
	assert_eq(boundary.completed_ticks_since(began), StarterEncounter.ENDURING_TICKS)
	var snapshot := ledger.capture(boundary)
	assert_eq(ledger.consume(refresh.origin, snapshot, boundary, 1).size(), 1)
	assert_null(ledger.weapon_bleed_since(&"player", boundary))
	var resumed := _bleed(&"player", CombatInstant.at_tick(212), 3)
	assert_true(ledger.apply(resumed, resumed.origin.committed_at, application))
	assert_eq(ledger.weapon_bleed_since(&"player", CombatInstant.at_tick(213)).tick, 212)


static func _bleed(owner: StringName, at: CombatInstant, activation: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.accepted = true
	hit.target = TARGET
	hit.target_life = 1
	hit.source = owner
	hit.source_life = 1
	hit.origin = CombatOrigin.new()
	hit.origin.owner = owner
	hit.origin.activation = activation
	hit.origin.committed_at = at
	return hit
