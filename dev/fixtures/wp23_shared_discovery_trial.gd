extends RefCounted
## Labeled eligibility lane. Both preparations and the ordinary ledger retain
## their production bindings. The flat combat course makes the earned tick repeatable.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const REALM := WorldTopology.OVERWORLD
const LANCE := SpectralLance.FAMILY
const SPEAR := PiercingMastery.DISCOVERY
const SEED := 3207


static func create(profile: ProfileStore, signer: CryptoKey, host: ProfileGrant.Binding,
		guest: ProfileGrant.Binding, learner: StringName = GUEST, settle_discoveries: bool = true) -> StarterEncounter:
	var catalog := ROSTER.compile()
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = StringName(host.run)
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = SoloStarterRun.RULES
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REALM, GUEST: REALM}
	var preparation := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""],
		prepared_candidates(), {})
	var progression := PartyProgression.begin(setup, {HOST: preparation, GUEST: preparation})
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [HOST, GUEST])
	if progression == null or floor == null:
		return null
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var build := StarterEncounter.Build.new()
		build.preparation = preparation
		build.powers = progression.reward_queue(seat)
		if seat == learner and not _learn_lance(build.powers):
			return null
		build.start = RealmSweep.Point.new(70, 128.0 if seat == learner else 200.0)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	var encounter := StarterEncounter.assemble(setup, HOST, floor, builds, progression)
	if encounter == null:
		return null
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		HOST: OrdinaryCurrency.begin(profile, host, signer, StarterEncounter.COMMON_CURRENCY),
		GUEST: OrdinaryCurrency.begin(profile, guest, signer, StarterEncounter.COMMON_CURRENCY),
	}
	if not encounter.bind_enemy_currency(accounts):
		return null
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/piercing_mastery"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 180.0
	enemy.attack_range = 30.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	if (not encounter.place_enemy(&"front", enemy, RealmSweep.Point.new(170, 128))
			or not encounter.place_enemy(&"rear", enemy, RealmSweep.Point.new(210, 128))
			or not encounter.require_shared_opening(var_to_bytes(["piercing-fixture", 1]))):
		return null
	if settle_discoveries:
		var discoveries := SharedStarterDiscoveries.create(profile, signer, catalog, host, guest)
		if not encounter.bind_shared_discoveries(discoveries):
			return null
	return encounter if encounter.begin_ordinary_session(profile) else null


static func prepared_candidates() -> Array[StringName]:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = LANCE
	return slots


static func _learn_lance(powers: RunRewardQueue) -> bool:
	for _attempt: int in 20:
		var offer := powers.read_offer(powers.earn(0))
		if offer == null:
			return false
		if offer.options.has(LANCE):
			return powers.select(offer.ordinal, LANCE) == RunRewardQueue.Selection.APPLIED
	return false
