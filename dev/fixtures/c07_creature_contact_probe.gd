extends Node
## Observe settled contact receipts from ordinary Sword actions in paired builds.

const ACTORS := 1
const WALL := 2
const OWNER := &"seat"
const MOVER := &"mover"
const RECEIVER := &"receiver"
const REALM := &"c07-contact"
const TUNING: StarterCombatRules = preload("res://src/catalog/starter_combat.tres")
const ROSTER: CatalogBundle = preload("res://src/catalog/starter_roster.tres")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]):
		get_tree().quit(2)
		return
	var cases := {
		"flame": _observe(&"R04", 0.0, 0.0, 0.0, 90.0, "contact"),
		"frost_before_wall": _observe(&"R05", 0.0, 92.0, 0.0, 89.0, "contact"),
		"wall_tie": _observe(&"R05", 0.0, 87.0, 0.0, 84.0, "clear"),
		"blocked": _observe(&"R05", 0.0, 84.0, 0.0, 81.0, "clear"),
		"tangent": _observe(&"R05", 0.0, 0.0, 6.0, 90.0, "clear"),
		"half_resisted": _observe(&"R05", 0.5, 0.0, 0.0, 80.0, "clear"),
		"fully_resisted": _observe(&"R05", 1.0, 0.0, 0.0, 70.0, "skipped"),
		"force_alone": _observe(&"", 0.0, 0.0, 0.0, 90.0, "skipped"),
	}
	var passed := cases.values().all(func(sample: Dictionary) -> bool: return sample.get("passed") == true)
	var receipt := JSON.stringify({"passed": passed, "cases": cases}, "\t") + "\n"
	var file := FileAccess.open(args[0].path_join("receipt.json"), FileAccess.WRITE)
	if file == null or not file.store_string(receipt):
		get_tree().quit(2)
		return
	file.close()
	print("C07_CREATURE_CONTACT passed=", passed, " cases=", cases.size())
	get_tree().quit(0 if passed else 1)


func _observe(element: StringName, resistance: float, wall_x: float, receiver_y: float, expected_x: float,
		expected: String) -> Dictionary:
	var geometry := RealmGeometry.new(REALM)
	var kernel := CombatKernel.new()
	if (not kernel.attach_geometry(geometry, WALL)
			or not _place(kernel, geometry, OWNER, 0.0, 0.0, CombatOrigin.Provenance.SEAT, 0.0)
			or not _place(kernel, geometry, MOVER, 70.0, 0.0, CombatOrigin.Provenance.SPAWN, resistance)
			or not _place(kernel, geometry, RECEIVER, 90.0, receiver_y, CombatOrigin.Provenance.SPAWN, 0.0)):
		return {"stage": "placement"}
	if wall_x > 0.0:
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(wall_x, -30.0)
		wall.last = RealmSweep.Point.new(wall_x, 30.0)
		if not geometry.add_segment(&"wall", 0, wall, WALL, false):
			return {"stage": "wall"}
	var catalog := ROSTER.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prepared := RunPreparation.select(catalog, &"H01", &"W01", [&"R03", element], slots, {&"R04": true, &"R05": true})
	var combat := StarterCombat.create(TUNING, catalog, prepared, kernel, geometry, OWNER, ACTORS, ACTORS, WALL)
	var target := PlayerTargeting.Candidate.new()
	target.id = MOVER
	target.position = geometry.circle_center(MOVER, 0)
	target.kind = PlayerTargeting.Kind.HOSTILE
	target.known = true
	target.compatible = true
	if combat == null or combat.try_weapon(1, PlayerTargeting.new(), [target]) != StarterCombat.Attempt.COMMITTED:
		return {"stage": "action"}
	var closed := kernel.resolve_next(CombatInstant.at_tick(1))
	if closed.result != CombatKernel.Result.CLOSED or closed.hits.size() != 1 or closed.hits[0].target != MOVER:
		return {"stage": "combat", "hits": closed.hits.size()}
	var x := snappedf(geometry.circle_center(MOVER, 0).x, 0.000001)
	var hp: Variant = kernel.actor_vitals(RECEIVER).hp.native_at_scale(0)
	var evidence := closed.hits[0].creature_contacts
	var contacts: Array[Array] = []
	var state := "skipped"
	if evidence != null:
		state = "uncertain" if not evidence.certified else ("clear" if evidence.first.is_empty() else "contact")
		for contact: CombatCreatureContact.Contact in evidence.first:
			contacts.append([contact.creature, contact.life, contact.mover_shape, contact.creature_shape,
				snappedf(contact.approach_distance, 0.000001), snappedf(contact.normal.x, 0.000001)])
	var wanted := [[RECEIVER, 1, 0, 0, 14.0, 1.0]] if expected == "contact" else []
	return {"passed": x == expected_x and hp == 100 and state == expected and contacts == wanted,
		"mover_x": x, "receiver_hp": hp, "contact_state": state, "contacts": contacts}


func _place(kernel: CombatKernel, geometry: RealmGeometry, id: StringName, x: float, y: float,
		side: CombatOrigin.Provenance, resistance: float) -> bool:
	var actor := CombatantState.new()
	actor.id = id
	actor.owner = id
	actor.realm = REALM
	actor.life = 1
	actor.provenance = side
	actor.max_hp = Quantity.from_count(100)
	actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
	actor.displacement_resistance = resistance
	return kernel.add_actor(actor) and geometry.add_circle(id, 0, RealmSweep.Point.new(x, y), 3.0, ACTORS)
