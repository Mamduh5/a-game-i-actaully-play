extends RefCounted
## Fixed encounter used by the eligibility and durable settlement witnesses.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const RULES := &"V42.6/R1"
const SEAT := &"player"
const FRONT := &"front"
const REAR := &"rear"
const RUN := &"wp21-piercing-mastery"
const REALM := WorldTopology.OVERWORLD
const LANCE := SpectralLance.FAMILY
const HERO := &"H01"
const WEAPON := &"W01"
const SEED := 3207
const ARMS := ["aligned", "screened", "off-axis", "unlearned"]


static func slots() -> Array[StringName]:
	var candidates: Array[StringName] = []
	candidates.resize(RunPreparation.CANDIDATE_SLOTS)
	candidates.fill(&"")
	candidates[0] = LANCE
	return candidates


static func setup(catalog: DefinitionCatalog) -> RunSetup:
	var launch := RunSetup.new()
	launch.role = RunSetup.Role.SOLO
	launch.run_id = RUN
	launch.authority_id = SEAT
	launch.epoch = 1
	launch.seed = SEED
	launch.rules_revision = RULES
	launch.catalog_revision = catalog.revision
	launch.challenge_id = &"normal"
	launch.initial_realms = {SEAT: REALM}
	return launch


static func assemble(launch: RunSetup, floor: WorldExploration, preparation: RunPreparation,
		powers: RunRewardQueue, arm: String) -> StarterEncounter:
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = powers
	build.start = RealmSweep.Point.new(70, 128)
	build.maximum_hp = Quantity.from_count(100)
	var encounter := StarterEncounter.assemble(launch, SEAT, floor, {SEAT: build})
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
	var rear_y := 174.0 if arm == "off-axis" else 128.0
	if (encounter == null or not encounter.place_enemy(FRONT, enemy, RealmSweep.Point.new(170, 128))
			or not encounter.place_enemy(REAR, enemy, RealmSweep.Point.new(210, rear_y))):
		return null
	if arm == "screened":
		var screen := RealmOutline.Edge.new()
		screen.first = RealmSweep.Point.new(189, 99)
		screen.last = RealmSweep.Point.new(189, 157)
		if not floor.geometry().add_segment(&"screen", 0, screen, WorldExploration.SEALED_BLOCKER, true):
			return null
	return encounter
