extends Node
## A disposable solo witness. A cold process receives a profile directory and
## reconstructs the action and encounter from the original SQLite frontier.

const LANE := preload("res://dev/fixtures/wp21_piercing_mastery_lane.gd")
const OFFERS := preload("res://src/catalog/starter_upgrade_offers.tres")
const PROFILE := "piercing-owner"
const FOREIGN := "piercing-other"
const DISCOVERY := "discovery/W04"
const ADMISSION := "fixture/piercing-admission"
const PURCHASE := "piercing-spear"
const LAST_TICK := 11

class BoundaryStore extends ProfileStore:
	var boundary: String
	var marker: String
	var observation: Dictionary

	func _commit_io() -> bool:
		var point := boundary
		boundary = ""
		if point == "refused":
			return false
		if point == "before":
			_park()
			return false
		var committed := super._commit_io()
		if committed and point == "after":
			_park()
		return committed

	func _park() -> void:
		var file := FileAccess.open(marker, FileAccess.WRITE)
		if file == null:
			return
		file.store_string(JSON.stringify(observation))
		file.close()
		# The driver terminates this fixture process before commit returns.
		OS.delay_msec(15000)

var _store := BoundaryStore.new()
var _catalog: DefinitionCatalog
var _setup: RunSetup
var _shop: ProfileShop
var _key: CryptoKey
var _binding: ProfileGrant.Binding
var _encounter: StarterEncounter
var _root: String
var _phase: String
var _arm: String
var _recipe: Dictionary
var _resolved: Dictionary
var _report: Dictionary


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_phase = args[0]
	_root = args[1]
	_catalog = LANE.ROSTER.compile()
	_setup = LANE.setup(_catalog)
	if _store.open(PROFILE, _root) != ProfileStore.OpenResult.OPENED:
		_finish(false, "profile")
		return
	_shop = ProfileShop.open(_store, _catalog, String(LANE.RULES), OFFERS.build(_catalog))
	if _shop == null:
		_finish(false, "shop")
		return
	match _phase:
		"start":
			if args.size() == 4 and args[2] in LANE.ARMS and args[3] in ["refused", "before", "after", "none"]:
				_start(args[2], args[3])
				return
		"replay":
			if args.size() == 2:
				_replay()
				return
		"inspect":
			if args.size() == 2:
				_report["state"] = _state(_store, _shop)
				_finish(true, "inspect")
				return
	_finish(false, "arguments")


func _start(arm: String, boundary: String) -> void:
	_arm = arm
	_key = Crypto.new().generate_rsa(2048)
	if _key == null or _key.save(_root.path_join("fixture-key.pem")) != OK or not _fund(_store):
		_finish(false, "provision")
		return
	_binding = ProfileGrant.Binding.new()
	_binding.run = String(LANE.RUN)
	_binding.rules = String(LANE.RULES)
	_binding.catalog = String(_catalog.revision)
	_binding.recipient = _store.identity()
	_binding.issuer = _key
	_binding.recipient_key = _key
	if ProfileGrantSettlement.retain_original_binding(_store, _binding, _key).status != ProfileStore.CommitResult.COMMITTED:
		_finish(false, "binding")
		return
	var build := _shop.prepare(LANE.HERO, LANE.WEAPON, [&"", &""], LANE.slots())
	var powers := RunRewardQueue.begin(build, RunRandom.new(_setup.seed), LANE.SEAT)
	var offer := powers.read_offer(powers.earn(0)) if powers != null else null
	if offer == null or offer.options.get(LANE.LANCE) != 1:
		_finish(false, "offer")
		return
	_recipe = _recipe_identity()
	_recipe["layout"] = arm
	_recipe["reward"] = {"earned": offer.earned_at, "ordinal": offer.ordinal, "options": offer.options,
		"choice": "" if arm == "unlearned" else String(LANE.LANCE)}
	_recipe["movement"] = [1, 1, String(PlayerCommand.MOVE_TO), 72, 128]
	var admission := ProfileMutation.new()
	admission.id = ADMISSION
	admission.rules = _binding.rules
	admission.catalog = _binding.catalog
	admission.frontier = _frontier(0, {"recipe": _recipe})
	if _store.commit_confirmed(admission).status != ProfileStore.CommitResult.COMMITTED:
		_finish(false, "admission")
		return
	# Exercise the persisted inputs immediately and again after a process loss.
	if not _read_recipe():
		_finish(false, "input_frontier")
		return
	if not _resolve_lane():
		_finish(false, "resolve")
		return
	_settle(boundary)


func _replay() -> void:
	_binding = _store.grant_binding(String(LANE.RUN), _store.identity())
	_key = CryptoKey.new()
	if (_binding == null or _key.load(_root.path_join("fixture-key.pem")) != OK
			or ProfileGrant.fingerprint(_key) != ProfileGrant.fingerprint(_binding.issuer)
			or not _read_recipe() or not _resolve_lane()):
		_finish(false, "cold_replay")
		return
	_settle("none")


func _recipe_identity() -> Dictionary:
	return {"schema": 1, "engine": Engine.get_version_info()["hash"], "run": _setup.identity(),
		"profile": _store.identity(), "binding": _binding.fields(),
		"build": [LANE.HERO, LANE.WEAPON, [&"", &""], LANE.slots()]}


func _read_recipe() -> bool:
	var row := _store.frontier(String(LANE.RUN))
	if (row.is_empty() or row["epoch"] != _setup.epoch
			or (row["tick"] == 0 and row["operation"] != ADMISSION)):
		return false
	var bytes: PackedByteArray = row["image"]
	var document: Variant = bytes_to_var(bytes)
	if not document is Dictionary or not document.get("recipe") is Dictionary:
		return false
	_recipe = document["recipe"]
	var identity := _recipe_identity()
	if _recipe.size() != identity.size() + 3:
		return false
	for field: String in identity:
		if _json(_recipe.get(field)) != _json(identity[field]):
			return false
	if _recipe.get("layout") not in LANE.ARMS or not _recipe.get("reward") is Dictionary:
		return false
	_arm = _recipe["layout"]
	var movement: Variant = _recipe.get("movement")
	return (movement is Array and movement.size() == 5 and movement[0] == 1 and movement[1] == 1
		and movement[2] == String(PlayerCommand.MOVE_TO) and movement[3] is int
		and movement[3] >= 70 and movement[3] <= 74 and movement[4] == 128)


func _resolve_lane() -> bool:
	var build := _shop.prepare(LANE.HERO, LANE.WEAPON, [&"", &""], LANE.slots())
	var powers := RunRewardQueue.begin(build, RunRandom.new(_setup.seed), LANE.SEAT)
	if powers == null:
		return false
	var offer := powers.read_offer(powers.earn(0))
	var reward: Dictionary = _recipe["reward"]
	if (offer == null or reward.size() != 4 or offer.earned_at != reward.get("earned")
			or offer.ordinal != reward.get("ordinal") or _json(offer.options) != _json(reward.get("options"))
			or reward.get("choice") not in ["", String(LANE.LANCE)]):
		return false
	var choice: StringName = StringName(reward["choice"])
	if not choice.is_empty() and powers.select(offer.ordinal, choice) != RunRewardQueue.Selection.APPLIED:
		return false
	var floor := WorldExploration.create(WorldTopology.generate(_setup.seed), [LANE.SEAT])
	if floor == null:
		return false
	_encounter = LANE.assemble(_setup, floor, build, powers, _arm)
	if _encounter == null:
		return false
	var input: Array = _recipe["movement"]
	var command := PlayerCommand.new(StringName(input[2]), float(input[3]), float(input[4]))
	var move := RunIntent.new(LANE.RUN, _setup.epoch, LANE.REALM, LANE.SEAT, int(input[0]), int(input[1]), command.action, command)
	if _encounter.submit(LANE.SEAT, move) != RunAuthority.Admission.QUEUED:
		return false
	var contacts: Array[Array] = []
	var facts: Array[Dictionary] = []
	var accepted: Array = []
	for tick: int in range(1, LAST_TICK + 1):
		if not _encounter.close_tick() or not _encounter.fault().is_empty():
			return false
		var closed := _encounter.closed_result()
		accepted.append_array(closed["accepted"])
		for outcome: Dictionary in closed["outcomes"]:
			if outcome.get("family") == LANE.LANCE and outcome.get("damage") and outcome.get("owner") == LANE.SEAT:
				contacts.append([outcome["target"], outcome["at"]])
				if outcome.has("discovery"):
					facts.append(outcome["discovery"])
		if not facts.is_empty():
			break
	if accepted != [move.receipt()] or facts.size() > 1:
		return false
	var closed_tick := _encounter.next_tick() - 1
	_resolved = {"tick": closed_tick, "contacts": contacts,
		"fact": facts.front() if not facts.is_empty() else {}, "accepted": accepted,
		"checkpoint": _json(_encounter.checkpoint()).sha256_text()}
	return true


func _settle(boundary: String) -> void:
	var entry := _state(_store, _shop)
	_report = {"arm": _arm, "input_sha256": _json(_recipe).sha256_text(), "resolution": _resolved, "entry": entry}
	var fact: Dictionary = _resolved["fact"]
	if fact.is_empty():
		_report["attempted"] = false
		_report["buy"] = _receipt(_shop.buy(PURCHASE, PiercingMastery.DISCOVERY))
		_report["state"] = _state(_store, _shop)
		_finish(_arm != "aligned", "ineligible")
		return
	if (fact.get("discovery") != PiercingMastery.DISCOVERY or fact.get("owner") != LANE.SEAT
			or fact.get("source") != LANE.LANCE or fact["second"][2] > _resolved["tick"]):
		_finish(false, "fact")
		return
	var award := ProfileGrantSettlement.Entitlement.new()
	award.binding = _binding
	award.occurrence = "piercing/" + _json([_setup.identity(), fact]).sha256_text()
	award.kind = ProfileGrant.Kind.DISCOVERY
	award.award = String(PiercingMastery.DISCOVERY)
	award.amount = Quantity.from_count(1)
	var envelope := ProfileGrant.sign_authorization(_binding, _key, award.occurrence, award.kind, award.award, award.amount)
	var signed_award := ProfileGrant.open_authorization(envelope, _binding)
	if signed_award == null:
		_finish(false, "signature")
		return
	var frontier := _frontier(_resolved["tick"], {"recipe": _recipe, "resolution": _resolved})
	var retained := _store.frontier(String(LANE.RUN))
	if (retained["tick"] != 0 and (retained["tick"] != frontier.tick or retained["image"] != frontier.image
			or retained["operation"] != signed_award.issue_id())):
		_finish(false, "closed_frontier")
		return
	_report["attempted"] = true
	_report["authorization"] = {"operation": signed_award.issue_id(), "envelope_sha256": signed_award.digest,
		"frontier_sha256": ProfileMutation.sha256(frontier.image)}
	_store.observation = _report
	_store.marker = _root.path_join("commit-boundary.json")
	_store.boundary = boundary if boundary != "none" else ""
	var award_result := ProfileGrantSettlement.issue(_store, _key, [award], frontier, _encounter)
	_report["issue"] = _receipt(award_result)
	_report["award_state"] = _state(_store, _shop)
	if boundary == "refused":
		_report["buy"] = _receipt(_shop.buy(PURCHASE, PiercingMastery.DISCOVERY))
		_report["state"] = _state(_store, _shop)
		_finish(award_result.status == ProfileStore.CommitResult.MISSING, "refused")
		return
	if _phase != "replay" or award_result.status not in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]:
		_finish(false, "issue")
		return
	_report["issue_again"] = _receipt(ProfileGrantSettlement.issue(_store, _key, [award], frontier, _encounter))
	_report["foreign"] = _foreign_check(envelope)
	_report["buy"] = _receipt(_shop.buy(PURCHASE, PiercingMastery.DISCOVERY))
	_report["buy_again"] = _receipt(_shop.buy(PURCHASE, PiercingMastery.DISCOVERY))
	_report["state"] = _state(_store, _shop)
	_finish(not _report["foreign"].is_empty(), "purchased")


func _foreign_check(envelope: PackedByteArray) -> Dictionary:
	var other := ProfileStore.new()
	if other.open(FOREIGN, _root) != ProfileStore.OpenResult.OPENED:
		return {}
	var other_shop := ProfileShop.open(other, _catalog, String(LANE.RULES), OFFERS.build(_catalog))
	if other_shop == null or not _fund(other):
		other.close()
		return {}
	var foreign := ProfileGrantSettlement.apply(other, _binding, _key, envelope)
	var state := _state(other, other_shop)
	state["apply"] = _receipt(foreign.receipt)
	state["acknowledgement"] = not foreign.acknowledgement.is_empty()
	state["buy"] = _receipt(other_shop.buy(PURCHASE, PiercingMastery.DISCOVERY))
	return state if other.close() else {}


func _fund(store: ProfileStore) -> bool:
	var control := ProfileMutation.new()
	control.id = "fixture/funded-control"
	control.rules = String(LANE.RULES)
	control.catalog = String(_catalog.revision)
	control.deltas[ProfileShop.COMMON] = Quantity.from_count(30)
	return store.commit_confirmed(control).status == ProfileStore.CommitResult.COMMITTED


func _frontier(tick: int, image: Dictionary) -> ProfileMutation.Frontier:
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = String(LANE.RUN)
	frontier.epoch = _setup.epoch
	frontier.tick = tick
	frontier.image = var_to_bytes(image)
	return frontier


func _state(store: ProfileStore, shop: ProfileShop) -> Dictionary:
	var spear := shop.prepare(LANE.HERO, PiercingMastery.DISCOVERY, [&"", &""], LANE.slots())
	var frontier := store.frontier(String(LANE.RUN))
	var purchase := store.lookup("progression/purchase/" + PURCHASE)
	return {"generation": store.checkpoint().get("generation", -1), "tick": frontier.get("tick", -1),
		"frontier_operation": frontier.get("operation", ""), "known": _balance(store, DISCOVERY),
		"claim": _receipt(store.lookup_claim(DISCOVERY)), "common": _balance(store, ProfileShop.COMMON),
		"access": ProfileProgression.Access.keys()[shop.equipment_access(PiercingMastery.DISCOVERY)],
		"priced": shop.equipment_purchase_ready(PiercingMastery.DISCOVERY),
		"prepared": String(spear.weapon) if spear != null else "", "purchase": _receipt(purchase)}


static func _balance(store: ProfileStore, id: String) -> int:
	var value := store.balance(id)
	return value.native_at_scale(0) if value != null else -1


static func _receipt(receipt: ProfileStore.Receipt) -> Dictionary:
	return {"status": ProfileStore.CommitResult.keys()[receipt.status], "id": receipt.id,
		"generation": receipt.generation, "digest": receipt.digest}


static func _json(value: Variant) -> String:
	return JSON.stringify(value, "", true, true)


func _finish(passed: bool, stage: String) -> void:
	var closed := _store.close()
	_report["passed"] = passed and closed
	_report["stage"] = stage
	print("WP21_PIERCING_SETTLEMENT ", _json(_report))
	get_tree().quit(0 if passed and closed else 1)
