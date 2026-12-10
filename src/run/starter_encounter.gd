class_name StarterEncounter
extends RunAuthority
## Composes the first native encounter without owning input devices or rendering.

const PLAYER_BODY := 4
const SIGHT := 420.0
const ENDURING_TICKS := 210
const COMMON_CURRENCY := ProfileShop.COMMON
const CONTAINER_REACH := 36.0
const GATEWAY_REACH := 36.0
const GATEWAY_PICK := 10.0
const RELIQUARY := &"regional/buried_reliquary"
const RELIQUARY_CLUE := &"regional/buried_reliquary/clue"
const RELIQUARY_PROFILE := &"lands_buried_reliquary"
const CLUE_REACH := 36.0
const CLUE_PICK := 10.0

class Build:
	var preparation: RunPreparation
	var powers: RunRewardQueue
	var start: RealmSweep.Point
	var maximum_hp: Quantity
	var physical_defense := Quantity.from_count(0)
	var magical_defense := Quantity.from_count(0)
	var transmutation_resonance := true
	var tether_resonance := false

class TargetSample:
	var at: RealmSweep.Point
	var velocity: RealmSweep.Point
	var life: int
	var tick: int

class Seat:
	var weapon: StarterWeapon
	var manual: StringName
	var rhythm: RelentlessRhythm
	var targeting := PlayerTargeting.new()
	var selected: StringName
	var combat: StarterCombat
	var powers: RunRewardQueue
	var aim_samples: Dictionary[StringName, TargetSample] = {}
	var speed: float
	var vault: VaultTravel
	var essence: SharedEssence
	var guardian: LivingGuardian
	var orbit: SpinningBlade
	var familiar: SketchFamiliar
	var mines: RunicMines
	var lance: SpectralLance
	var shard: RicochetShard
	var tether: ArcaneTether
	var piercing_mastery: PiercingMastery
	var companion_mastery: CompanionMastery
	var unified_offensive: UnifiedOffensive
	var impact_mastery: GeometryOfImpact
	var tempo := BattleTempo.new()
	var tempo_bonus: int
	var peak_damage: Quantity
	var convergence: ConvergingForce
	var qualified_area_attack := false
	var unbroken_motion: UnbrokenMotion
	var tracks_enduring_influence := false
	var formation: LivingFormation

class EnemyEarning:
	var amount: Quantity
	var radius: float
	var life: int
	var occurrence: String
	var presence: RunEncounterPresence

class ReinforcementRewards:
	var common: int
	var experience: int

class ContainerPickup:
	var contents: WorldExploration.ContainerContents
	var recipients: Array[OrdinaryCurrency] = []
	var mutation: ProfileMutation
	var flushed: bool

class Fighter:
	var id: StringName
	var at: RealmSweep.Point
	var radius: float
	var hp: Quantity
	var maximum: Quantity
	var enemy: bool
	var chilled: bool

	func at_pose(pose: RealmSweep.Point) -> Fighter:
		var fighter := Fighter.new()
		fighter.id = id
		fighter.at = PlayerControlState.copy_point(pose)
		fighter.radius = radius
		fighter.hp = hp
		fighter.maximum = maximum
		fighter.enemy = enemy
		fighter.chilled = chilled
		return fighter

class View:
	var player: Fighter
	var others: Array[Fighter] = []
	var threats: Array[WorldEnemy.Threat] = []
	var cues: Array[StarterCombat.Cue] = []
	var mines: Array[RealmSweep.Point] = []
	var darts: Array[RealmSweep.Point] = []
	var lances: Array[RealmSweep.Point] = []
	var tethers: Array[Array] = []
	var familiars: Array[RealmSweep.Point] = []
	var tick: int
	var epoch: int
	var realm: StringName
	var gateway: RealmSweep.Point
	var observatory: Array[RunObservatoryGateway.Mark] = []
	var preparation: RunAuthority.ArenaPreparation
	var barrier: Quantity
	var selected: StringName
	var manual_ready: bool
	var terminal: CombatKernel.Terminal
	var defeated: bool
	var cleared: bool

var _floor: WorldExploration
var _tuning: StarterCombatRules
var _objects: WorldObjectField
var _reliquary_clue: RealmSweep.Point
var _reliquary_site: RealmSweep.Point
var _geometry: RealmGeometry
var _kernel := CombatKernel.new()
var _activity: WorldActivity
var _party: RunParty
var _seats: Dictionary[StringName, Seat] = {}
var _enemies: Array[StringName] = []
var _earning_accounts: Dictionary[StringName, OrdinaryCurrency] = {}
var _enemy_earnings: Dictionary[StringName, EnemyEarning] = {}
var _enemy_experience: Dictionary[StringName, Quantity] = {}
var _reinforcement_rewards: Dictionary[StringName, ReinforcementRewards] = {}
var _pending_pickups: Array[ContainerPickup] = []
var _progression: PartyProgression
var _pending_reward: Dictionary = {}
var _solo_discovery_gate: Callable
var _shared_discoveries: SharedStarterDiscoveries
var _parked_projection := false
var _terminal_receipt_pending := false
var _terminal_payout: RunVictoryPayout
var _terminal_award: ProfileMutation
var _fault: StringName
var _staged_inputs: Array[RunIntent] = []
var _resolved_frame: WorldActivity.Frame
var _normal_gateway: RunFinalGateway
var _observatory_gateway: RunObservatoryGateway
var _final_floor: RealmGeometry
var _gateway_inputs: Array[RunIntent] = []
var _enduring_minimum_hp := Quantity.from_count(150)
var _guest_link_changes: Array[bool] = []
var _closed_guest_links: Array[bool] = []


## The run owner supplies already prepared builds and their own reward queues.
static func assemble(setup: RunSetup, host: StringName, floor: WorldExploration,
		builds: Dictionary[StringName, Build], progression: PartyProgression = null) -> StarterEncounter:
	if (setup == null or not setup.is_valid_for(setup.authority_id) or floor == null
			or builds.size() != setup.initial_realms.size() or not builds.has(host)
			or (progression != null and not progression.can_cross_gateway(setup.identity(), setup.epoch, 0))):
		return null
	var encounter := StarterEncounter.new()
	encounter._progression = progression
	encounter._floor = floor
	encounter._geometry = floor.geometry()
	# Resolve the typed resource after the encounter and catalog scripts have loaded.
	encounter._tuning = load("res://src/catalog/starter_combat.tres") as StarterCombatRules
	if encounter._tuning == null:
		return null
	# Object resources can also be the entry point for a standalone arena.
	var object_catalog := load("res://src/world/objects/world_objects.tres") as WorldObjectCatalog
	encounter._objects = WorldObjectField.create(floor, object_catalog, WorldActivity.ACTORS | PLAYER_BODY)
	if encounter._objects == null:
		return null
	encounter._activity = WorldActivity.new(encounter._kernel, setup.seed)
	if not encounter._activity.register_realm(floor, encounter._objects):
		return null
	var draft := encounter._geometry.fork()
	var actors: Dictionary[StringName, StringName] = {}
	for seat: StringName in setup.identity()["initial_realms"]:
		var build := builds.get(seat) as Build
		if (build == null or setup.initial_realms[seat] != encounter._geometry.realm_id
				or floor.view(seat).is_empty()
				or (progression != null and not progression.owns_seat(seat, build.preparation, build.powers))
				or not encounter._prepare_seat(seat, build, setup.catalog_revision)):
			encounter._geometry.adopt(draft)
			return null
		actors[seat] = seat
	var realms: Dictionary[StringName, RealmGeometry] = {encounter._geometry.realm_id: encounter._geometry}
	encounter._party = RunParty.begin(setup, host, encounter._kernel, realms, actors, WorldExploration.BLOCKER)
	if (encounter._party == null or not encounter.start(setup, setup.authority_id)
			or not encounter._party.attach_currency_authority(encounter)):
		encounter._geometry.adopt(draft)
		return null
	for seat: StringName in actors:
		floor.observe_seat(seat, encounter._geometry.realm_id, builds[seat].start)
	return encounter


func _prepare_seat(id: StringName, build: Build, revision: StringName) -> bool:
	if (build == null or build.preparation == null or build.preparation.catalog_revision != revision
			or build.powers == null or build.powers.bound_seat != id
			or build.start == null or _floor.module_at(build.start).is_empty()
			or build.maximum_hp == null or build.maximum_hp.sign_value <= 0):
		return false
	var placement := _geometry.certify_circle_snapshot(_geometry.realm_id, build.start,
		WorldExploration.STARTER_RADIUS, WorldExploration.BLOCKER)
	if placement == null or not placement.contacts.is_empty() or not placement.unresolved.is_empty():
		return false
	var actor := CombatantState.new()
	var prep := build.preparation
	actor.id = id
	actor.owner = id
	actor.life = 1
	actor.provenance = CombatOrigin.Provenance.SEAT
	actor.realm = _geometry.realm_id
	actor.max_hp = _entry_amount(prep, &"maximum_hp", build.maximum_hp)
	actor.physical.rating = _entry_amount(prep, &"physical_defense", build.physical_defense)
	actor.magical.rating = _entry_amount(prep, &"magical_defense", build.magical_defense)
	if actor.max_hp == null or actor.physical.rating == null or actor.magical.rating == null:
		return false
	actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
	var margin := _tuning.close_call_margin if prep.hero == StarterCombatRules.ACROBAT else 0.0
	if (not _tuning.prepare_hero(actor, build.preparation) or not _kernel.add_actor(actor)
			or not _kernel.bind_vital_exchange(id, build.powers, _tuning)
			or not _kernel.bind_fracture(id, build.powers)
			or not _kernel.bind_convergence(id, build.powers, prep.weapon, WorldActivity.ACTORS)
			or not _kernel.bind_collision_burst(id, build.powers, WorldActivity.ACTORS)
			or not _kernel.bind_death_bloom(id, build.powers, WorldActivity.ACTORS)
			or not _kernel.bind_reprisal(id, build.powers, _tuning, WorldActivity.ACTORS)
			or not _geometry.add_circle(id, 0, build.start, WorldExploration.STARTER_RADIUS, PLAYER_BODY)
			or not _activity.track_player(id, margin)):
		return false
	var seat := Seat.new()
	var movement_bonus := float(prep.upgrade_basis_points(&"movement")) / RunPreparation.BASIS_POINTS
	seat.speed = PlayerControlState.REFERENCE_SPEED * (1.0 + movement_bonus)
	seat.weapon = _tuning.weapon_for(build.preparation.weapon)
	seat.powers = build.powers
	seat.rhythm = RelentlessRhythm.new(id, seat.weapon.id)
	seat.tracks_enduring_influence = &"R01" in prep.runes() and prep.weapon in [&"W01", &"W02", &"W03"]
	if (prep.hero in [StarterCombatRules.UNDYING, StarterCombatRules.ACROBAT, StarterCombatRules.CONDUCTOR]
			and prep.weapon in [&"W01", &"W02", &"W03"]):
		seat.unbroken_motion = UnbrokenMotion.new(id, seat.weapon.id)
	match build.preparation.hero:
		LivingFormation.HERO:
			if not _kernel.bind_formation_impacts(id):
				return false
			seat.manual = LivingFormation.ID
			seat.formation = LivingFormation.new(id, _floor, build.powers)
		StarterCombatRules.UNDYING: seat.manual = StarterCombatRules.SIPHON
		StarterCombatRules.ACROBAT: seat.manual = StarterCombatRules.VAULT
		StarterCombatRules.CONDUCTOR: seat.manual = StarterCombatRules.HARMONIC_BURST
		StarterCombatRules.CHRONOMANCER: seat.manual = StarterCombatRules.TIME_FRACTURE
		StarterCombatRules.GRAVITY_WEAVER: seat.manual = StarterCombatRules.SINGULARITY
		SharedEssence.HERO:
			seat.manual = LivingGuardian.MANUAL
			seat.essence = SharedEssence.new(id, prep.weapon)
			seat.guardian = LivingGuardian.new(_kernel, _geometry, id, build.powers, seat.essence,
				prep.upgrade_basis_points(&"manual_cooldown_recovery"), WorldActivity.ACTORS | PLAYER_BODY)
			if not _activity.track_guardian(seat.guardian.actor_id):
				return false
		StarterCombatRules.BLOODBOUND: seat.manual = StarterCombatRules.CRIMSON_OFFERING
		StarterCombatRules.ALCHEMIST: seat.manual = CombatTransmutation.ID
		_: return false
	var foes := WorldActivity.ACTORS
	var walls := WorldExploration.BLOCKER
	if prep.weapon in GeometryOfImpact.WEAPONS and &"R03" in prep.runes():
		if not _kernel.bind_impact_discovery(id, foes):
			return false
		seat.impact_mastery = GeometryOfImpact.new(id, prep.weapon)
	seat.combat = StarterCombat.create(_tuning, build.preparation.catalog, build.preparation,
		_kernel, _geometry, id, foes, foes, walls, build.powers, _objects, build.transmutation_resonance)
	seat.familiar = SketchFamiliar.create(_kernel, _geometry, id, build.powers, foes, walls, seat.essence, seat.combat)
	seat.mines = RunicMines.create(id, build.powers, _kernel, _geometry, foes, walls, seat.combat)
	seat.lance = SpectralLance.create(id, build.powers, _kernel, _geometry, foes, walls, seat.combat)
	seat.shard = RicochetShard.create(id, build.powers, _kernel, _geometry, foes, walls, seat.combat)
	seat.tether = ArcaneTether.create(id, build.powers, _kernel, _geometry, foes, walls, seat.combat, build.tether_resonance)
	seat.piercing_mastery = PiercingMastery.new(id)
	seat.companion_mastery = CompanionMastery.new(id)
	seat.convergence = ConvergingForce.new(id)
	if (seat.combat == null or seat.familiar == null or seat.mines == null
			or seat.lance == null or seat.shard == null or seat.tether == null):
		return false
	seat.orbit = SpinningBlade.new(id, _kernel, _geometry, build.powers, seat.combat, foes, walls)
	_seats[id] = seat
	return true


static func _entry_amount(prep: RunPreparation, stat: StringName, authored: Quantity) -> Quantity:
	if authored == null or authored.sign_value < 0:
		return null
	var bonus := prep.upgrade_basis_points(stat)
	return authored.multiply(Quantity.from_count(RunPreparation.BASIS_POINTS + bonus, 4)) if bonus != 0 else authored


## The composition supplies one persisted profile account per initialized
## seat. Seat IDs and profile IDs need not be the same.
func bind_enemy_currency(accounts: Dictionary[StringName, OrdinaryCurrency]) -> bool:
	if (_party == null or next_tick() != 1 or not _earning_accounts.is_empty()
			or accounts.size() != _seats.size()):
		return false
	var host := _party.host_seat()
	var local: OrdinaryCurrency = accounts.get(host)
	if local == null or not local.is_local_recipient():
		return false
	var ordered: Array[OrdinaryCurrency] = []
	for seat: StringName in _party.initialized_seats():
		var account: OrdinaryCurrency = accounts.get(seat)
		if (not local.shares_issuer_with(account) or account.account() != COMMON_CURRENCY
				or account.is_local_recipient() != (seat == host)):
			return false
		ordered.append(account)
	if not _attach_ordinary_currency_batch(ordered):
		return false
	_earning_accounts = accounts.duplicate()
	return true


## The recipe describes the host's authored world and starting placements.
## Capture the actual prepared queues and original recipients with that recipe.
func require_shared_opening(recipe: PackedByteArray) -> bool:
	if (_progression == null or _party == null or _seats.size() < 2 or recipe.is_empty()
			or recipe.size() > ProfileMutation.MAX_BYTES or _earning_accounts.size() != _seats.size()):
		return false
	var prepared := _progression.frontier(0)
	if prepared == null:
		return false
	var recipients: Array[Array] = []
	for seat: StringName in _party.initialized_seats():
		var binding := _earning_accounts[seat].original_binding_digest()
		if binding.is_empty():
			return false
		recipients.append([seat, binding])
	return _require_host_opening(var_to_bytes([1, Engine.get_version_info()["hash"], recipe, prepared.image, recipients]))


func matches_shared_opening(image: PackedByteArray) -> bool:
	return _host_opening != null and _host_opening.image == image


## Replay an already verified original opening without touching either wallet.
func _begin_detached_shared_opening_replay() -> bool:
	if (_detached_replay or _host_opening == null or _closed_tick != 0 or _closing != null
			or _resolving or _ordinary_session != null or not _fault.is_empty()):
		return false
	_detached_replay = true
	_ordinary_opening_required = false
	_ordinary_currency.clear()
	return true


func _activate_detached_shared(profile: ProfileStore) -> bool:
	if (not _detached_replay or not _parked_projection or _ordinary_session != null or _replay_staged
			or _ordinary_ending or _gateway != null or _resolving or has_unpublished_tick()
			or not _fault.is_empty() or _party.terminal != CombatKernel.Terminal.ACTIVE):
		return false
	var session := ProfileOrdinarySession.reopen_confirmed(profile, _host_opening, _identity["rules"], _identity["catalog"])
	if session == null or _earning_accounts.size() != _seats.size():
		return false
	var accounts: Array[OrdinaryCurrency] = []
	for seat: StringName in _party.initialized_seats():
		var account: OrdinaryCurrency = _earning_accounts.get(seat)
		if account == null or not session.tracks(account) or account.oldest_eligible_usec() >= 0:
			return false
		accounts.append(account)
	if (_party.status_ids().get(SharedStarterOpening.GUEST) == &"disconnected"
			and not set_shared_guest_connected(true)):
		return false
	_ordinary_session = session
	_ordinary_currency = accounts
	_ordinary_opening_required = true
	_detached_replay = false
	_parked_projection = false
	return true


## Compare the closed starter projection before the final-arena transition.
func closed_shared_replay_witness() -> String:
	if (_identity.get("role") != RunSetup.Role.HOST or _epoch != _identity["epoch"]
			or _progression == null or _party == null or _party.terminal != CombatKernel.Terminal.ACTIVE
			or _fault != &"" or not _guest_link_changes.is_empty() or checkpoint().is_empty()):
		return ""
	var world := _activity.snapshot()
	var floor_state := _floor.checkpoint()
	var progression := _progression.frontier(_closed_tick)
	if world.get("tick") != _closed_tick or floor_state.is_empty() or progression == null:
		return ""
	return ProfileMutation.sha256(var_to_bytes([world, floor_state, progression.image, _party.status_ids()]))


func closed_shared_combatant_ledgers() -> String:
	if (_identity.get("role") != RunSetup.Role.HOST or _epoch != _identity["epoch"]
			or not _fault.is_empty() or checkpoint().is_empty()):
		return ""
	var image := _kernel.closed_actor_ledger_image(_closed_tick)
	return "" if image.is_empty() else ProfileMutation.sha256(image)


func _matches_replayed_guest_view(publication: SharedRecoveryFrame) -> bool:
	if (not _detached_replay or has_unpublished_tick() or not _fault.is_empty() or publication == null
			or publication.epoch != _epoch or publication.tick != _closed_tick or _epoch != _identity["epoch"]):
		return false
	var view := _closed_view_for(SharedStarterOpening.GUEST)
	if view == null:
		return false
	var bytes := RecipientView.pack_encounter_cut(view, _epoch, publication.baseline, view.realm,
		_party.status_ids(), _floor)
	return publication.matches(SharedRecoveryFrame.publication(_epoch, _closed_tick, publication.baseline, bytes))


func _matches_replayed_guest_reward(publication: SharedRewardWire.Publication) -> bool:
	if (not _detached_replay or has_unpublished_tick() or not _fault.is_empty() or publication == null
			or publication.tick != _closed_tick or _epoch != _identity["epoch"]):
		return false
	var run: StringName = _identity["run"]
	var guest := SharedStarterOpening.GUEST
	if publication.stage == SharedRewardWire.Stage.OFFER:
		var offer := reward_offer(guest, publication.ordinal)
		return (offer != null
			and ProfileMutation.sha256(SharedRewardWire.offer(run, _epoch, offer)) == publication.digest)
	if publication.stage != SharedRewardWire.Stage.RESULT:
		return false
	for outcome: Dictionary in closed_result()["outcomes"]:
		if (outcome.get("seat") == guest and outcome.has("request_sequence")
				and outcome.get("reward") == publication.ordinal
				and ProfileMutation.sha256(SharedRewardWire.result(run, _epoch, outcome)) == publication.digest):
			return true
	return false


func place_object(id: StringName, profile: StringName, at: RealmSweep.Point) -> bool:
	return (_party != null and _host_opening == null and next_tick() == 1 and not has_unpublished_tick()
		and _objects.place(id, profile, at))


func place_buried_reliquary(at: RealmSweep.Point, clue: RealmSweep.Point) -> bool:
	if (_reliquary_clue != null or _objects == null or _host_opening != null or next_tick() != 1 or has_unpublished_tick()
			or at == null or clue == null or _floor.module_at(at) != WorldTopology.ANCHORS[2]
			or _floor.module_at(clue) != WorldTopology.ANCHORS[2]
			or not _floor.reserve_route_approach(RELIQUARY_CLUE, clue, true)):
		return false
	if not _objects.can_place_buried_cache(RELIQUARY, RELIQUARY_PROFILE, at):
		_floor.release_route_approach(RELIQUARY_CLUE)
		return false
	_reliquary_clue = PlayerControlState.copy_point(clue)
	_reliquary_site = PlayerControlState.copy_point(at)
	return true


func configure_normal_gateway(arena: RealmGeometry, arrivals: Dictionary[StringName, RealmSweep.Point]) -> bool:
	if _normal_gateway != null or _host_opening != null or next_tick() != 1 or has_unpublished_tick():
		return false
	_normal_gateway = RunFinalGateway.register(self, _party, _floor, arena, arrivals,
		GATEWAY_REACH, GATEWAY_PICK, _progression)
	if _normal_gateway == null:
		return false
	_final_floor = arena
	return true


## The final encounter supplies its Creator actor and authored payout when ready.
func configure_creator_victory(creator: StringName, profile: ProfileStore, common: Quantity,
		rare: Quantity, bonus_account: String, bonus: Quantity) -> bool:
	var preparation := arena_preparation(_progression)
	if (preparation == null or preparation.remaining_ticks != 0 or _ordinary_session == null
			or not _ordinary_session.is_open() or not _ordinary_session.uses(profile)):
		return false
	var payout := RunVictoryPayout.prepare(profile, _identity, _party.host_seat(),
		_earning_accounts, common, rare, bonus_account, bonus, _progression)
	return _party.configure_creator_victory(creator, payout)


func configure_solo_observatory(arrivals: Dictionary[StringName, RealmSweep.Point]) -> bool:
	if (_identity.get("role") != RunSetup.Role.SOLO or _normal_gateway == null or _observatory_gateway != null
			or next_tick() != 1 or has_unpublished_tick()):
		return false
	if _floor.early_observatory_center() == null:
		return true
	_observatory_gateway = RunObservatoryGateway.register(self, _party, _floor, _final_floor, arrivals, _progression)
	return _observatory_gateway != null


func enable_unified_offensive() -> bool:
	if _seats.is_empty() or _host_opening != null or next_tick() != 1 or has_unpublished_tick():
		return false
	for id: StringName in _seats:
		var seat := _seats[id]
		seat.unified_offensive = UnifiedOffensive.new(id, seat.weapon.id)
	return true


func enable_world_scaling() -> bool:
	return (_party != null and _host_opening == null and next_tick() == 1 and not has_unpublished_tick()
		and _activity.enable_enemy_scaling(_party.initialized_seats().size()))


func schedule_foundry_vent(center: RealmSweep.Point) -> bool:
	return (_party != null and _host_opening == null and _ordinary_session == null and next_tick() == 1
		and not has_unpublished_tick() and _activity.schedule_foundry_vent(center))


func schedule_citadel_collapse(center: RealmSweep.Point) -> bool:
	return (_party != null and _host_opening == null and _ordinary_session == null and next_tick() == 1
		and not has_unpublished_tick() and _activity.schedule_citadel_collapse(center))


func configure_world_population(world: WorldActivity.PopulationLimit,
		regions: Dictionary[StringName, WorldActivity.PopulationLimit]) -> bool:
	return (_party != null and _host_opening == null and _ordinary_session == null
		and next_tick() == 1 and not has_unpublished_tick() and _activity.configure_population_limits(world, regions))


## The opening owns the source and its reward amounts for the lifetime of the run.
func schedule_reinforcement(site: WorldActivity.SpawnSite, common_reward: int, experience_reward: int) -> bool:
	if (_party == null or _host_opening != null or _ordinary_session != null or next_tick() != 1
			or has_unpublished_tick() or site == null or site.realm != _geometry.realm_id
			or site.warning_ticks <= 0 or common_reward < 0 or experience_reward < 0
			or (site.rules != null and site.rules.hunter and site.hunter_kind == WorldActivity.HunterKind.NONE)
			or (common_reward > 0 and _earning_accounts.is_empty())
			or (experience_reward > 0 and _progression == null) or not _activity.schedule_spawn(site)):
		return false
	var rewards := ReinforcementRewards.new()
	rewards.common = common_reward
	rewards.experience = experience_reward
	_reinforcement_rewards[site.id] = rewards
	return true


func place_enemy(id: StringName, rules: WorldEnemy.Rules, at: RealmSweep.Point,
		common_reward: int = 0, experience_reward: int = 0) -> bool:
	if (_party == null or _host_opening != null or next_tick() != 1 or has_unpublished_tick() or common_reward < 0 or experience_reward < 0
			or (experience_reward > 0 and _progression == null)
			or (common_reward > 0 and (_earning_accounts.is_empty() or rules == null))):
		return false
	var earning: EnemyEarning
	if common_reward > 0:
		earning = _enemy_earning(id, common_reward, rules.radius, at, 0)
		if earning == null:
			return false
	if not _activity.introduce_enemy(id, _geometry.realm_id, rules, at):
		return false
	_track_enemy(id, earning, experience_reward)
	return true


func _admit_reinforcement(site: StringName, id: StringName, radius: float, at: RealmSweep.Point, tick: int) -> bool:
	var rewards: ReinforcementRewards = _reinforcement_rewards.get(site)
	if rewards == null:
		return false
	var earning: EnemyEarning
	if rewards.common > 0:
		earning = _enemy_earning(id, rewards.common, radius, at, tick)
		if earning == null:
			return false
	_track_enemy(id, earning, rewards.experience)
	return true


func _enemy_earning(id: StringName, common: int, radius: float, at: RealmSweep.Point, tick: int) -> EnemyEarning:
	var earning := EnemyEarning.new()
	earning.amount = Quantity.from_count(common)
	earning.radius = radius
	earning.occurrence = "enemy/" + JSON.stringify([_geometry.realm_id, id]).sha256_text()
	return earning if _sample_presence(earning, 1, at, CombatInstant.at_tick(tick)) else null


func _track_enemy(id: StringName, earning: EnemyEarning, experience: int) -> void:
	if earning != null:
		_enemy_earnings[id] = earning
	if experience > 0:
		_enemy_experience[id] = Quantity.from_count(experience)
	_enemies.append(id)
	_enemies.sort()


func fault() -> StringName:
	return _fault


func enemies_defeated(ids: Array[StringName]) -> bool:
	if ids.is_empty() or has_unpublished_tick():
		return false
	for id: StringName in ids:
		var vitals := _kernel.actor_vitals(id)
		if id not in _enemies or vitals == null or vitals.hp.sign_value > 0:
			return false
	return true


func bind_shared_discoveries(discoveries: SharedStarterDiscoveries) -> bool:
	if (_host_opening == null or _ordinary_session != null or _shared_discoveries != null
			or discoveries == null or not discoveries.matches_opening(_host_opening.run, _earning_accounts)):
		return false
	_shared_discoveries = discoveries
	return true


func reward_ordinals(seat: StringName) -> Array[int]:
	if _progression == null or has_unpublished_tick() or not _seats.has(seat):
		return []
	return _seats[seat].powers.pending_ordinals()


func reward_offer(seat: StringName, ordinal: int) -> RunRewardQueue.Offer:
	if _progression == null or has_unpublished_tick() or not _seats.has(seat):
		return null
	return _progression.offer(seat, ordinal)


## The current opening's adapter supplies the controlled seat and reliable sequence.
func stage_shared_reward(seat: StringName, epoch: int, sequence: int,
		ordinal: int, option: StringName) -> Admission:
	if shared_reward_epoch() == 0 or not _party.can_choose_reward(seat):
		return Admission.INACTIVE
	return submit(seat, RunIntent.choose_reward(_identity["run"], epoch, _realms[seat], seat,
		next_tick(), sequence, ordinal, option))


func shared_reward_epoch() -> int:
	return _epoch if (_host_opening != null and _progression != null
		and not _host_opening_pending() and can_open_earning_group() and not _resolving) else 0


## The trusted local adapter stages at most one request for its seat per tick.
func request_local_reward(seat: StringName, ordinal: int, option: StringName) -> bool:
	if (_identity.get("role") != RunSetup.Role.SOLO or _resolving or _closed_tick >= MAX_TICK
			or not _pending_reward.is_empty() or not can_open_earning_group()
			or not _party.can_control(seat) or reward_offer(seat, ordinal) == null):
		return false
	_pending_reward = {"run": _identity["run"], "epoch": _epoch, "tick": next_tick(),
		"seat": seat, "ordinal": ordinal, "option": option}
	return true


## Local replay supplies the original seat and boundary, then uses normal admission.
func replay_local_reward(bound_seat: StringName, value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var request: Dictionary = value
	if (request.size() != 6 or not request.get("run") is StringName or request["run"] != _identity.get("run")
			or not request.get("epoch") is int or request["epoch"] != _epoch
			or not request.get("tick") is int or request["tick"] != next_tick()
			or not request.get("seat") is StringName or request["seat"] != bound_seat
			or not request.get("ordinal") is int or not request.get("option") is StringName):
		return false
	return request_local_reward(bound_seat, request["ordinal"], request["option"])


## Compare the closed inputs, progression and observed finish of a solo proof.
func solo_replay_witness() -> String:
	var saved := checkpoint()
	return "" if saved.is_empty() else _solo_witness(saved, closed_result())


func _solo_witness(saved: Dictionary, observation: Dictionary) -> String:
	if (_identity["role"] != RunSetup.Role.SOLO or _progression == null or not _fault.is_empty()):
		return ""
	var progress := _progression.frontier(saved["tick"])
	var seat := _party.host_seat()
	var pose := _geometry.circle_center(seat, 0)
	var actor := _kernel.actor_snapshot(seat)
	if progress == null or pose == null or actor == null:
		return ""
	var outcomes: Array[Dictionary] = []
	for outcome: Dictionary in observation["outcomes"]:
		# Detached discovery replay cannot settle profile currency. The
		# original pickup receipt stays in the ordinary ledger.
		if not (outcome.has("container") and outcome.has("issued")):
			outcomes.append(outcome)
	var witnessed := observation.duplicate()
	witnessed["outcomes"] = outcomes
	return ProfileMutation.sha256(var_to_bytes([saved, progress.image, witnessed,
		pose.x, pose.y, QuantityCodec.encode(actor.hp.amount), QuantityCodec.encode(_total_barrier(actor))]))


func party_statuses() -> Dictionary[StringName, StringName]:
	var unavailable: Dictionary[StringName, StringName] = {}
	return unavailable if _projection_pending() else _party.status_ids()


func movement_state(seat: StringName, baseline: int, serial: int) -> MovementSnapshot:
	if _projection_pending():
		return null
	var tick := _party.closed_tick
	var member := _party.view(seat, CombatInstant.at_tick(tick))
	if member == null:
		return null
	var state := MovementSnapshot.new()
	state.epoch = _epoch
	state.baseline = baseline
	state.revision = _geometry.compatible_revision(WorldExploration.BLOCKER)
	state.serial = serial
	state.tick = tick
	state.acknowledged = movement_acknowledgement(seat)
	state.position = member.position
	state.movement = _party.movement_input(seat)
	state.speed = _movement_speed(seat, tick + 1)
	state.radius = _geometry.circle_radius(seat, 0)
	state.permits_prediction = _party.can_control(seat) and _seats[seat].vault == null
	return state


func world_scope(seat: StringName) -> StringName:
	if _resolving or _projection_pending():
		return &""
	return _realms.get(seat, &"")


func set_shared_guest_connected(connected: bool) -> bool:
	if _host_opening == null or _party == null or has_unpublished_tick() or _resolving:
		return false
	var guest := SharedStarterOpening.GUEST
	if not _party.set_guest_connected(guest, connected, next_tick()):
		return false
	if not connected:
		retire_reliable_interactions(_identity["run"], _epoch, guest, _realms[guest])
	_guest_link_changes.append(connected)
	return true


func closed_input_frame() -> Dictionary:
	var frame := super.closed_input_frame()
	if not frame.is_empty() and not _closed_guest_links.is_empty():
		frame["guest_links"] = _closed_guest_links.duplicate()
	return frame


## Reapply the original host's connection changes before admitting that tick's inputs.
func stage_recovered_inputs(frame: Dictionary) -> bool:
	if not frame.has("guest_links"):
		return super.stage_recovered_inputs(frame)
	var changes: Variant = frame["guest_links"]
	if (not _detached_replay or _host_opening == null or _replay_staged or _resolving or has_unpublished_tick()
			or not can_open_earning_group() or frame.size() != 8 or frame.get("run") != _identity["run"]
			or frame.get("epoch") != _epoch or frame.get("tick") != next_tick() or not changes is Array
			or changes.is_empty()):
		return false
	var connected: bool = _party.status_ids().get(SharedStarterOpening.GUEST) != &"disconnected"
	for change: Variant in changes:
		if not change is bool or change == connected:
			return false
		connected = change
	for change: bool in changes:
		if not set_shared_guest_connected(change):
			return false
	var admitted := frame.duplicate()
	admitted.erase("guest_links")
	return super.stage_recovered_inputs(admitted)


func recipient_exploration(seat: StringName) -> WorldExploration:
	return _floor if _floor != null and world_scope(seat) == _floor.geometry().realm_id else null


func recipient_terrain_cells(seat: StringName) -> Array[Vector2i]:
	var realm := world_scope(seat)
	if _floor != null and realm == _floor.geometry().realm_id:
		return _floor.view(seat)["explored"]
	var cells: Array[Vector2i] = []
	if realm == RunSetup.FINAL_REALM:
		const SIDE := int(float(WorldTopology.MODULE_SIZE) / WorldExploration.EXPLORATION_CELL)
		for x: int in SIDE:
			for y: int in SIDE:
				cells.append(Vector2i(x, y))
	return cells


func disclosed_movement_edges(seat: StringName) -> Array[RealmOutline.Edge]:
	if _geometry == null or world_scope(seat) != _geometry.realm_id:
		return []
	return DisclosedTerrain.edges(_geometry.segments(WorldExploration.BLOCKER), recipient_terrain_cells(seat))


## Only the seat's authenticated recipient may see this pending balance.
func pending_seat_currency(id: StringName) -> Quantity:
	var tracker: OrdinaryCurrency = _earning_accounts.get(id)
	return tracker.pending_amount() if tracker != null else null


func can_open_earning_group() -> bool:
	return (_party != null and _party.terminal == CombatKernel.Terminal.ACTIVE and _fault.is_empty()
		and (_detached_replay or _earning_accounts.is_empty() or _ordinary_session != null) and super.can_open_earning_group())


func _supports_action(action: StringName) -> bool:
	return (action in PlayerCommand.ACTIONS
		or (action == RunIntent.CHOOSE_REWARD and _host_opening != null and _progression != null))


func settle_orderly_quit() -> bool:
	if (_party.settlement_pending or (_closing != null and _closing.resolved)) and not close_tick():
		return false
	if not _pending_pickups.is_empty() and (not close_tick() or not _pending_pickups.is_empty()):
		return false
	return super.settle_orderly_quit()


func settle_terminal_currency() -> bool:
	if _resolving and _has_discovery_writer():
		# Keep the activity marker open while a terminal discovery awaits its receipt.
		_terminal_receipt_pending = true
		return flush_ordinary_currency()
	return super.settle_terminal_currency()


func _has_discovery_writer() -> bool:
	return (not _detached_replay and (_shared_discoveries != null
		or (_identity["role"] == RunSetup.Role.SOLO and _solo_discovery_gate.is_valid())))


func _settle_victory_award(payout: RunVictoryPayout, mutation: ProfileMutation) -> bool:
	if _detached_replay:
		return false
	if not _resolving or not _has_discovery_writer():
		return super._settle_victory_award(payout, mutation)
	_victory_write_pending = true
	_seal_ordinary_session()
	if (mutation == null or not belongs_to(StringName(mutation.frontier.run), mutation.frontier.epoch)
			or not flush_ordinary_currency()):
		return false
	_terminal_payout = payout
	_terminal_award = mutation
	return true


func victory_award_pending() -> bool:
	return super.victory_award_pending() or _terminal_receipt_pending


func _confirm_resolved_tick(tick: int, closing: ClosingTick) -> bool:
	if _detached_replay:
		if not _fault.is_empty() or _party.terminal != CombatKernel.Terminal.ACTIVE:
			return false
		return _confirm_shared_discovery(tick, closing, true)
	if not closing.important_grants_confirmed:
		if _fault.is_empty():
			if _shared_discoveries != null and not _confirm_shared_discovery(tick, closing):
				return false
			if (_identity["role"] == RunSetup.Role.SOLO and _solo_discovery_gate.is_valid()
					and not _confirm_solo_discovery(tick, closing)):
				return false
		elif _terminal_award != null:
			return false
		closing.important_grants_confirmed = true
		_terminal_payout = null
		_terminal_award = null
		_victory_write_pending = false
	if _terminal_receipt_pending:
		_terminal_receipt_pending = not super.settle_terminal_currency()
	return not _terminal_receipt_pending


func _confirm_solo_discovery(tick: int, closing: ClosingTick) -> bool:
	if _terminal_award != null:
		return _settle_solo_discovery(tick, closing)
	for outcome: Dictionary in closing.outcomes:
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("owner") == _party.host_seat():
			return _settle_solo_discovery(tick, closing)
		if outcome.get("seat") == _party.host_seat() and _acquired_recipe(outcome):
			return _settle_solo_discovery(tick, closing)
	return true


func _acquired_recipe(outcome: Dictionary) -> bool:
	var seat: Seat = _seats.get(outcome.get("seat", &""))
	return (seat != null and outcome.get("selection") == RunRewardQueue.Selection.APPLIED
		and seat.powers.has_acquired_form(outcome["choice"]))


func _settle_solo_discovery(tick: int, closing: ClosingTick) -> bool:
	var observation := _observation_at(tick, closing.accepted.duplicate(true),
		closing.conflicts.duplicate(true), closing.overflowed.duplicate(), closing.outcomes)
	if not _pending_reward.is_empty():
		observation["reward_request"] = _pending_reward.duplicate()
	var witness := func() -> String: return _solo_witness(_checkpoint_at(tick), observation)
	return bool(_solo_discovery_gate.call(_epoch, observation, witness, _terminal_award))


func _confirm_shared_discovery(tick: int, closing: ClosingTick, verify_existing := false) -> bool:
	var facts: Array[Dictionary] = []
	for outcome: Dictionary in closing.outcomes:
		if outcome.has("discovery"):
			facts.append(outcome["discovery"])
		if _acquired_recipe(outcome):
			facts.append({"owner": outcome["seat"], "recipe": outcome["choice"],
				"ordinal": outcome["reward"], "tick": tick})
	if not facts.is_empty():
		var progress := _progression.frontier(tick)
		if _shared_discoveries == null or progress == null or (not verify_existing and not flush_ordinary_currency()):
			return false
		var input := [closing.accepted, closing.conflicts, closing.overflowed, closing.watermarks]
		if not _shared_discoveries.confirm(_epoch, tick, _host_opening.image, _checkpoint_at(tick),
				progress.image, input, facts, _terminal_award, verify_existing):
			return false
	elif _terminal_award != null:
		return not verify_existing and _terminal_payout.confirm(_terminal_award)
	return true


func close_tick() -> bool:
	if _gateway != null:
		return _exit == Exit.ACTIVE and _finish_gateway(retry_gateway())
	if not super.close_tick():
		return false
	if not _guest_link_changes.is_empty() or not _closed_guest_links.is_empty():
		_closed_guest_links.assign(_guest_link_changes)
		_guest_link_changes.clear()
	if not _pending_reward.is_empty():
		_observation["reward_request"] = _pending_reward
		_pending_reward = {}
	var interactions := _gateway_inputs
	_gateway_inputs = []
	if _fault.is_empty() and _party.terminal == CombatKernel.Terminal.ACTIVE:
		for intent: RunIntent in interactions:
			var result := GatewayResult.REFUSED
			if intent.tick < RunParty.COLLAPSE_TICK and _observatory_gateway != null:
				if _observatory_gateway.turn(intent):
					continue
				result = _observatory_gateway.enter(intent)
			elif _normal_gateway != null:
				result = _normal_gateway.interact(intent)
			if result != GatewayResult.REFUSED:
				return _finish_gateway(result)
	return true


func _finish_gateway(result: GatewayResult) -> bool:
	if result == GatewayResult.SETTLEMENT_WAIT:
		return false
	if result != GatewayResult.ENTERED:
		return true
	_geometry = _final_floor
	_objects = null
	_enemies.clear()
	_enemy_earnings.clear()
	_enemy_experience.clear()
	_reinforcement_rewards.clear()
	for id: StringName in _seats:
		var seat := _seats[id]
		_floor.observe_seat(id, &"", null)
		seat.vault = null
		seat.selected = &""
		seat.targeting = PlayerTargeting.new()
		seat.aim_samples.clear()
		seat.combat.enter_arena(_geometry)
		seat.orbit.enter_arena(_geometry)
		seat.familiar.enter_arena(_geometry)
		seat.mines.enter_arena(_geometry)
		seat.lance.enter_arena(_geometry)
		seat.shard.enter_arena(_geometry)
		seat.tether.enter_arena(_geometry)
		if seat.guardian != null:
			seat.guardian.enter_arena(_geometry)
	if not _activity.enter_arena():
		_fault = &"arena_transition"
	return true


func _resolve_tick(_tick: int, accepted: Array[RunIntent], _streams: RunRandom) -> Array[Dictionary]:
	_staged_inputs = accepted
	return []


func _finish_resolved_tick(tick: int, outcomes: Array[Dictionary]) -> bool:
	if _resolved_frame == null:
		_resolved_frame = _activity.advance(tick, self, _prepare_player_turn.bind(tick, _staged_inputs, outcomes),
			_observe_wave, _admit_reinforcement, _play.bind(tick, _staged_inputs, outcomes))
		if _resolved_frame == null and _activity.waiting_for_storage():
			return false
		_staged_inputs.clear()
		if _resolved_frame == null:
			_fault = _activity.fault() if not _activity.fault().is_empty() else &"encounter_boundary"
			outcomes.assign([{"fault": _fault}])
			return true
	if not _settle_container_pickups(outcomes):
		return false
	if not _fault.is_empty():
		outcomes.assign([{"fault": _fault}])
		return true
	if not _party.close_tick(tick):
		if _party.settlement_pending:
			return false
		_fault = &"encounter_boundary"
		outcomes.assign([{"fault": _fault}])
		return true
	var frame := _resolved_frame
	_resolved_frame = null
	for pulse: WorldExploration.FormationPulse in frame.formation_pulses:
		var architect: Seat = _seats.get(pulse.origin.owner)
		if architect != null and architect.formation != null:
			architect.formation.observe_pulse(pulse.member, pulse.center, tick)
	for closed: CombatKernel.WaveResult in frame.combat:
		if not _award_enemy_experience(closed, tick):
			_fault = &"experience_frontier"
			outcomes.assign([{"fault": _fault}])
			return true
		var area: BeyondTheBoundary
		for hit: CombatKernel.Hit in closed.hits:
			if hit.accepted:
				var owner: Seat = _seats.get(hit.source)
				var tempo_rank := owner.powers.rank(BattleTempo.ID) if owner != null else 0
				if tempo_rank > 0:
					var current := _kernel.actor_vitals(hit.source)
					if current.hp.sign_value > 0:
						owner.tempo.observe(hit, hit.source, owner.weapon.id, current.life, tick, tempo_rank,
							owner.powers.rank(StarterCombatRules.LINGERING_ESSENCE))
				var outcome := {"at": closed.due.tick, "family": hit.family, "owner": hit.origin.owner,
					"target": hit.target, "damage": hit.dealt_hostile_damage(), "eliminated": hit.eliminated,
					"pushed": hit.displacement != null}
				if hit.family == &"W05":
					outcome["stage"] = "shockwave" if hit.stage == CombatAction.Stage.SHOCKWAVE else "impact"
				if hit.family == SpectralLance.FAMILY and _seats.has(hit.origin.owner):
					var discovery := _seats[hit.origin.owner].piercing_mastery.observe(hit, closed.due.tick)
					if not discovery.is_empty():
						outcome["discovery"] = discovery
				if (hit.eliminated and hit.family == SketchFamiliar.FAMILY and _seats.has(hit.origin.owner)
						and _activity.has_enemy(hit.target)):
					var discovery := _seats[hit.origin.owner].companion_mastery.observe(hit, closed.due)
					if not discovery.is_empty():
						outcome["discovery"] = discovery
				if hit.inward_center != null and _seats.has(hit.origin.owner):
					var convergence := _seats[hit.origin.owner].convergence.observe(hit, closed.due.tick)
					if not convergence.is_empty():
						outcome["discovery"] = convergence
				if (owner != null and owner.impact_mastery != null and hit.displacement != null
						and _activity.has_enemy(hit.target)):
					var impact_fact := owner.impact_mastery.observe(hit, closed.due)
					if not impact_fact.is_empty():
						outcome["discovery"] = impact_fact
				outcomes.append(outcome)
				if owner != null and owner.unified_offensive != null and _activity.elite_or_boss(hit.target):
					var fact := owner.unified_offensive.observe(hit, closed.due, _kernel.actor_vitals(hit.source),
						_kernel.actor_vitals(hit.target))
					if not fact.is_empty():
						outcomes.append({"discovery": fact})
				if _seats.has(hit.source) and _enemies.has(hit.target):
					var attacker: Seat = _seats[hit.source]
					var fact := attacker.rhythm.observe(hit, closed.due)
					if not fact.is_empty():
						outcomes.append({"discovery": fact})
				if owner != null and owner.unbroken_motion != null and _activity.has_enemy(hit.target):
					owner.unbroken_motion.observe_hit(hit, closed.due)
				if (hit.family in [&"W01", &"W03"] and _seats.has(hit.origin.owner)
						and not _seats[hit.origin.owner].qualified_area_attack and _activity.has_enemy(hit.target)):
					if area == null:
						area = BeyondTheBoundary.new()
					var area_fact := area.observe(hit, closed.due)
					if not area_fact.is_empty():
						_seats[hit.origin.owner].qualified_area_attack = true
						outcomes.append({"discovery": area_fact})
	for id: StringName in frame.near_misses:
		if not _party.can_control(id):
			continue
		if not _seats[id].combat.record_close_call(tick):
			_fault = &"close_call_frontier"
			outcomes.assign([{"fault": _fault}])
			return true
		outcomes.append({"seat": id, "close_call": true})
	for evasion: WorldEnemy.GroundEvasion in frame.ground_evasions:
		var seat := _seats[evasion.seat]
		if seat.unbroken_motion != null:
			seat.unbroken_motion.observe_evasion(evasion)
	var now := CombatInstant.at_tick(tick)
	for id: StringName in _seats:
		if not _party.can_control(id):
			continue
		var seat := _seats[id]
		if seat.tracks_enduring_influence:
			var fact := _kernel.sustained_weapon_bleed(id, now, ENDURING_TICKS, _enduring_minimum_hp)
			if not fact.is_empty():
				seat.tracks_enduring_influence = false
				fact["discovery"] = StarterCombatRules.LINGERING_ESSENCE
				fact["owner"] = id
				outcomes.append({"discovery": fact})
		if seat.unbroken_motion != null:
			var life := _kernel.actor_vitals(id).life
			var fact := seat.unbroken_motion.claim(tick, life)
			if not fact.is_empty():
				outcomes.append({"discovery": fact})
				seat.unbroken_motion = null
	if not _kernel.arena_started():
		for id: StringName in _seats:
			var state := _party.view(id, now)
			_floor.observe_seat(id, state.realm if state.alive else &"", state.position)
	return true


## Move before the announced position is checked for clearance.
func _prepare_player_turn(tick: int, accepted: Array[RunIntent], outcomes: Array[Dictionary]) -> bool:
	if not _pending_reward.is_empty():
		var seat: StringName = _pending_reward["seat"]
		var ordinal: int = _pending_reward["ordinal"]
		var option: StringName = _pending_reward["option"]
		outcomes.append(_resolve_reward(seat, ordinal, option))
	for intent: RunIntent in accepted:
		if intent.action == RunIntent.CHOOSE_REWARD and _party.can_choose_reward(intent.seat_id):
			var outcome := _resolve_reward(intent.seat_id, intent.reward_ordinal, intent.reward_option)
			outcome["request_sequence"] = intent.sequence
			outcomes.append(outcome)
		if intent.action in [PlayerCommand.MOVE_AXES, PlayerCommand.MOVE_TO, PlayerCommand.AIM]:
			_party.apply_input(intent.seat_id, intent.command)
	for id: StringName in _seats:
		var member := _seats[id]
		member.tempo_bonus = 0
		member.peak_damage = null
		var rank := member.powers.rank(BattleTempo.ID)
		if rank > 0:
			var vitals := _kernel.actor_vitals(id)
			var bonus := member.tempo.bonus(tick, vitals.life, rank)
			if vitals.hp.sign_value > 0 and bonus > 0:
				var prepared := member.powers.prepared_frequency_basis_points()
				if (not _kernel.advance_tempo(id, tick, bonus, prepared, member.weapon.cooldown_ticks)
						or not member.combat.advance_tempo(bonus)):
					return false
				member.tempo_bonus = bonus
				member.peak_damage = BattleTempo.peak_damage(bonus, rank)
				member.mines.advance_tempo(tick, bonus)
		var before: RealmSweep.Point
		if member.unbroken_motion != null and member.vault == null and _party.can_control(id):
			before = _geometry.circle_center(id, 0)
		var at := _move_seat(id, tick)
		if at == null:
			return false
		if before != null:
			_activity.record_ground_step(id, before, at)
	return true


## Newly admitted bodies and their earning rules are available to every delivery.
func _play(tick: int, accepted: Array[RunIntent], outcomes: Array[Dictionary]) -> bool:
	var targets: Dictionary[StringName, Array] = {}
	for id: StringName in _seats:
		targets[id] = _targets(_geometry.circle_center(id, 0), _seats[id], tick)
	if not _sample_enemy_earnings(CombatInstant.at_tick(tick)):
		return false
	if not _stage_container_pickups():
		return false
	for intent: RunIntent in accepted:
		var id := intent.seat_id
		var seat := _seats[id]
		if intent.action == RunIntent.CHOOSE_REWARD or not _party.can_control(id):
			continue
		var command := intent.command
		var at := _geometry.circle_center(id, 0)
		var pointer := RealmSweep.Point.new(command.x, command.y)
		match intent.action:
			PlayerCommand.MANUAL:
				var result := _try_manual(id, tick, pointer)
				if result == StarterCombat.Attempt.FAULT:
					return false
				outcomes.append({"seat": id, "manual": result == StarterCombat.Attempt.COMMITTED})
			PlayerCommand.TARGET:
				seat.selected = seat.targeting.select(at, pointer, seat.combat.weapon_target_reach(), targets[id])
			PlayerCommand.INTERACT:
				if _party.apply_input(id, command):
					continue
				if intent.realm_id != WorldTopology.OVERWORLD:
					continue
				if _inspect_reliquary(id, at, pointer):
					outcomes.append({"seat": id, "revealed_object": RELIQUARY})
					continue
				if _normal_gateway != null and (intent.tick >= RunParty.COLLAPSE_TICK or _observatory_gateway != null):
					_gateway_inputs.append(intent)
	for id: StringName in _seats:
		var seat := _seats[id]
		if seat.vault != null and not _activity.mark_airborne(id):
			return false
		if _party.can_control(id):
			var weapon := seat.combat.try_weapon(tick, seat.targeting, targets[id], [], {}, seat.peak_damage)
			if weapon == StarterCombat.Attempt.FAULT:
				return false
			if weapon == StarterCombat.Attempt.COMMITTED:
				outcomes.append({"seat": id, "weapon": seat.weapon.id})
		if (not seat.orbit.advance(tick, {}, seat.tempo_bonus, seat.peak_damage, targets[id])
				or not seat.combat.advance(tick, targets[id], seat.targeting)
				or not seat.familiar.advance(tick, targets[id], seat.tempo_bonus, seat.peak_damage)
				or not seat.mines.advance(tick, seat.peak_damage) or not seat.lance.advance(tick, targets[id], seat.peak_damage)
				or not seat.shard.advance(tick, targets[id]) or not seat.tether.advance(tick, targets[id])):
			return false
		if seat.guardian != null and not seat.guardian.advance(tick, targets[id]):
			return false
	return true


func _resolve_reward(seat: StringName, ordinal: int, option: StringName) -> Dictionary:
	var result := (_progression.compensate_if_stale(seat, ordinal) if option.is_empty()
		else _progression.select(seat, ordinal, option))
	return {"seat": seat, "reward": ordinal, "choice": option, "selection": result}


func _inspect_reliquary(seat: StringName, from: RealmSweep.Point, cursor: RealmSweep.Point) -> bool:
	var clue := _reliquary_clue
	if (_objects == null or clue == null or from == null or _seats[seat].vault != null
			or (from.x - clue.x) ** 2 + (from.y - clue.y) ** 2 > CLUE_REACH ** 2
			or (cursor.x - clue.x) ** 2 + (cursor.y - clue.y) ** 2 > CLUE_PICK ** 2
			or not _visible(from, clue) or not _objects.place(RELIQUARY, RELIQUARY_PROFILE, _reliquary_site, true)):
		return false
	_reliquary_clue = null
	_reliquary_site = null
	_floor.release_route_approach(RELIQUARY_CLUE)
	return true


func _stage_container_pickups() -> bool:
	if _objects == null or _earning_accounts.is_empty():
		return true
	var stock: Dictionary[StringName, ContainerPickup] = {}
	for id: StringName in _party.initialized_seats():
		if (not _party.can_control(id) or _seats[id].vault != null or _realms[id] != _geometry.realm_id
				or _kernel.actor_vitals(id).hp.sign_value <= 0):
			continue
		for contents: WorldExploration.ContainerContents in _objects.reachable_contents(id, 0, CONTAINER_REACH):
			if contents.item != &"ordinary_currency":
				continue
			var pickup: ContainerPickup = stock.get(contents.placement)
			if pickup == null:
				pickup = ContainerPickup.new()
				pickup.contents = contents
				stock[contents.placement] = pickup
			pickup.recipients.append(_earning_accounts[id])
	var ids := stock.keys()
	ids.sort()
	var host := _earning_accounts[_party.host_seat()]
	for id: StringName in ids:
		var pickup := stock[id]
		pickup.mutation = host.draft_container_pickup(_geometry.realm_id, pickup.contents, pickup.recipients)
		if pickup.mutation == null:
			return false
		_pending_pickups.append(pickup)
	return true


func _settle_container_pickups(outcomes: Array[Dictionary]) -> bool:
	if _pending_pickups.is_empty():
		return true
	var host := _earning_accounts[_party.host_seat()]
	while not _pending_pickups.is_empty():
		var pickup := _pending_pickups.front() as ContainerPickup
		if not pickup.flushed:
			if not _detached_replay:
				for recipient: OrdinaryCurrency in pickup.recipients:
					if not flush_ordinary_currency(recipient.recipient()):
						return false
			pickup.flushed = true
		var status := host.settle_container_pickup(pickup.mutation, _detached_replay)
		match status:
			ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE:
				if _floor.consume_container_contents(pickup.contents):
					outcomes.append({"container": pickup.contents.placement, "issued": status == ProfileStore.CommitResult.COMMITTED})
					_pending_pickups.pop_front()
					continue
			ProfileStore.CommitResult.MISSING, ProfileStore.CommitResult.UNAVAILABLE, ProfileStore.CommitResult.UNKNOWN:
				return false
		_fault = &"container_settlement"
		return true
	return true


func _movement_speed(id: StringName, tick: int) -> float:
	var seat := _seats[id]
	return seat.speed * seat.combat.movement_multiplier(tick) * _kernel.voluntary_movement_multiplier(id, tick)


func _move_seat(id: StringName, tick: int) -> RealmSweep.Point:
	var seat := _seats[id]
	var charging := seat.combat.tracks_ground_charge()
	if seat.vault == null:
		var start := _geometry.circle_center(id, 0) if charging and _party.can_control(id) else null
		var at := _party.step_movement(id, _movement_speed(id, tick), 1.0 / 60.0)
		return at if not charging or (at != null and seat.combat.record_ground_step(tick, start, at)) else null
	if charging and not seat.combat.record_ground_step(tick, null, null):
		return null
	var controlled := _party.can_control(id)
	var advanced := seat.vault.advance(_geometry) if controlled else seat.vault.settle_if_interrupted(_geometry, false)
	if not advanced:
		return null
	if not seat.vault.airborne():
		seat.vault = null
	return _geometry.circle_center(id, 0)


func _try_manual(id: StringName, tick: int, pointer: RealmSweep.Point) -> StarterCombat.Attempt:
	var seat := _seats[id]
	if seat.formation != null:
		var actor := _kernel.actor_snapshot(id)
		if not actor.cooldown_ready(seat.manual, CombatInstant.at_tick(tick)):
			return StarterCombat.Attempt.REJECTED
		var occupied: Array[RealmSweep.Point] = []
		for body: StringName in _seats.keys() + _enemies:
			var at := _geometry.circle_center(body, 0)
			if at != null:
				occupied.append(at)
		return (StarterCombat.Attempt.COMMITTED if seat.formation.place(tick, pointer, occupied,
			seat.combat.commit_formation.bind(tick), actor.life) else StarterCombat.Attempt.REJECTED)
	if seat.guardian != null:
		return seat.guardian.summon(tick, pointer)
	if seat.manual != StarterCombatRules.VAULT:
		return seat.combat.try_manual(tick, pointer)
	if seat.vault != null or not _kernel.actor_snapshot(id).cooldown_ready(seat.manual, CombatInstant.at_tick(tick)):
		return StarterCombat.Attempt.REJECTED
	var pending := VaultTravel.plan(_geometry, id, pointer, _tuning.vault_distance, _tuning.vault_steps)
	if pending == null:
		return StarterCombat.Attempt.REJECTED
	var attempt := seat.combat.commit_vault(tick)
	if attempt == StarterCombat.Attempt.COMMITTED:
		seat.vault = pending
	return attempt


func _observe_wave(closed: CombatKernel.WaveResult) -> bool:
	for id: StringName in _seats:
		var seat := _seats[id]
		if seat.vault != null:
			var actor := _kernel.actor_vitals(id)
			if actor == null or not seat.vault.settle_if_interrupted(_geometry, actor.hp.sign_value > 0):
				return false
			if not seat.vault.airborne():
				seat.vault = null
	if not _party.observe_combat(closed):
		return false
	if not _queue_enemy_earnings(closed):
		return false
	for seat: Seat in _seats.values():
		if (seat.guardian != null and closed.terminal == CombatKernel.Terminal.ACTIVE
				and not seat.guardian.retire_ended(closed.due.tick)):
			return false
		if not seat.aim_samples.is_empty():
			for hit: CombatKernel.Hit in closed.hits:
				var motion := hit.displacement
				if motion != null and (motion.start.x != motion.finish.x or motion.start.y != motion.finish.y):
					seat.aim_samples.erase(hit.target)
		seat.combat.observe_closed_group(closed)
		seat.familiar.observe_closed_group(closed)
		seat.lance.observe_closed_group(closed)
		seat.shard.observe_closed_group(closed)
		seat.tether.observe_closed_group(closed)
		seat.orbit.observe(closed)
		if seat.essence != null:
			seat.essence.observe(closed)
	return true


func _sample_enemy_earnings(now: CombatInstant) -> bool:
	for id: StringName in _enemy_earnings:
		var actor := _kernel.actor_vitals(id)
		if actor == null:
			return false
		if actor.hp.sign_value > 0 and not _sample_presence(_enemy_earnings[id], actor.life,
				_geometry.circle_center(id, 0), now):
			return false
	return true


func _sample_presence(earning: EnemyEarning, life: int, at: RealmSweep.Point, now: CombatInstant) -> bool:
	if at == null:
		return false
	if earning.presence != null and earning.life == life:
		return earning.presence.observe(now, at)
	earning.life = life
	earning.presence = RunEncounterPresence.start(_party, StringName(earning.occurrence),
		_geometry.realm_id, at, earning.radius, now)
	return earning.presence != null


func _queue_enemy_earnings(closed: CombatKernel.WaveResult) -> bool:
	var allocations: Dictionary[OrdinaryCurrency, Dictionary] = {}
	var consumed: Array[StringName] = []
	for hit: CombatKernel.Hit in closed.eliminations:
		var earning: EnemyEarning = _enemy_earnings.get(hit.target)
		if (earning == null or not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT
				or not _seats.has(hit.origin.owner)):
			continue
		var at := _geometry.circle_center(hit.target, 0)
		if (earning.presence == null or earning.life != hit.target_life) and not _sample_presence(earning, hit.target_life, at, closed.due):
			return false
		if at == null or not earning.presence.settle(closed.due, at):
			return false
		var recipients := earning.presence.recipients()
		if recipients.is_empty():
			earning.presence = null
			continue
		for seat: StringName in recipients:
			var account := _earning_accounts[seat]
			if _detached_replay:
				if not account.has_confirmed_earning(earning.occurrence, earning.amount):
					return false
				continue
			var empty: Dictionary[String, Quantity] = {}
			var sources: Dictionary[String, Quantity] = allocations.get_or_add(account, empty)
			sources[earning.occurrence] = earning.amount
		consumed.append(hit.target)
	if not allocations.is_empty() and not _accrue_closed_ordinary(allocations):
		return false
	for id: StringName in consumed:
		_enemy_earnings.erase(id)
	return true


func _award_enemy_experience(closed: CombatKernel.WaveResult, tick: int) -> bool:
	for hit: CombatKernel.Hit in closed.eliminations:
		var amount: Quantity = _enemy_experience.get(hit.target)
		if (amount == null or not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT
				or not _seats.has(hit.origin.owner)):
			continue
		var source := StringName("enemy/" + JSON.stringify([_geometry.realm_id, hit.target]).sha256_text())
		var verdict := _progression.grant_xp(source, amount, tick)
		if verdict not in [PartyProgression.Award.APPLIED, PartyProgression.Award.DUPLICATE]:
			return false
	return true


func _targets(from: RealmSweep.Point, seat: Seat, tick: int) -> Array[PlayerTargeting.Candidate]:
	var result: Array[PlayerTargeting.Candidate] = []
	var observe_motion := seat.powers.rank(Sharpsight.ID) > 0
	for id: StringName in _enemies:
		var actor := _kernel.actor_vitals(id)
		var at := _geometry.circle_center(id, 0)
		if actor.hp.sign_value <= 0 or not _visible(from, at):
			continue
		var candidate := PlayerTargeting.Candidate.new()
		candidate.id = id
		candidate.kind = PlayerTargeting.Kind.HOSTILE
		candidate.position = at
		candidate.pick_radius = _geometry.circle_radius(id, 0)
		candidate.known = true
		candidate.compatible = true
		if observe_motion:
			var sample: TargetSample = seat.aim_samples.get(id)
			if sample == null:
				sample = TargetSample.new()
				seat.aim_samples[id] = sample
			elif sample.life == actor.life and sample.tick == tick - 1:
				candidate.velocity = RealmSweep.Point.new(at.x - sample.at.x, at.y - sample.at.y)
				candidate.previous_velocity = sample.velocity
			sample.at = at
			sample.velocity = candidate.velocity
			sample.life = actor.life
			sample.tick = tick
		result.append(candidate)
	for candidate: PlayerTargeting.Candidate in seat.combat.object_attack_candidates():
		if candidate.compatible and _visible(from, candidate.position, candidate.id):
			result.append(candidate)
	return result


## Shared with the local renderer and evidence sampler. It omits off-view
## actors, their projectiles, and hidden source identities for warnings.
func view_for(id: StringName) -> View:
	if _projection_pending():
		return null
	return _closed_view_for(id)


## A verified detached cut can supply a filtered snapshot during synchronization.
func _allow_parked_projection() -> bool:
	if not _detached_replay or has_unpublished_tick() or not _fault.is_empty():
		return false
	_parked_projection = true
	return true


func _projection_pending() -> bool:
	return has_unpublished_tick() or (_host_opening_pending() and not _parked_projection)


func _closed_view_for(id: StringName) -> View:
	var seat: Seat = _seats.get(id)
	if seat == null:
		return null
	var actor := _kernel.actor_snapshot(id)
	var pose := _geometry.circle_center(id, 0)
	var view := View.new()
	view.tick = _party.closed_tick
	view.realm = actor.realm
	view.epoch = _epoch
	if _normal_gateway != null:
		view.gateway = _normal_gateway.revealed_location()
		view.preparation = _normal_gateway.preparation()
	if _observatory_gateway != null and view.tick < RunParty.COLLAPSE_TICK:
		view.observatory = _observatory_gateway.view_for(id)
	view.player = _fighter(id, false)
	view.terminal = _party.terminal
	view.defeated = _party.defeated
	view.manual_ready = (not seat.manual.is_empty() and _party.can_control(id) and seat.vault == null
		and (seat.guardian == null or seat.guardian.ready_at(view.tick + 1))
		and actor.cooldown_ready(seat.manual, CombatInstant.at_tick(view.tick + 1)))
	view.barrier = _total_barrier(actor)
	var momentum := seat.combat.momentum_meter(view.tick)
	if momentum != null:
		view.cues.append(momentum)
	view.cleared = not _enemies.is_empty()
	for enemy: StringName in _enemies:
		var target := _fighter(enemy, true)
		if target.hp.sign_value > 0:
			view.cleared = false
			if _visible(pose, target.at):
				view.others.append(target)
				if enemy == seat.selected:
					view.selected = enemy
	for ally: StringName in _seats:
		if ally != id:
			var avatar := _fighter(ally, false)
			if _visible(pose, avatar.at):
				view.others.append(avatar)
	for threat: WorldEnemy.Threat in _activity.threats(_geometry.realm_id):
		if _visible(pose, threat.center) and (threat.origin == null or _visible(pose, threat.origin)):
			view.threats.append(threat)
	for cue: StarterCombat.Cue in _activity.spine_cues(_geometry.realm_id):
		if _visible(pose, cue.position):
			view.cues.append(cue)
	for other: Seat in _seats.values():
		if other.formation != null and _geometry == _floor.geometry():
			view.cues.append_array(other.formation.visible_cues(pose, SIGHT, view.tick))
		if other.guardian != null:
			for guardian_cue: StarterCombat.Cue in other.guardian.cues():
				if _visible(pose, guardian_cue.position):
					view.cues.append(guardian_cue)
		for cue: StarterCombat.Cue in other.combat.cues():
			var sample := cue.visibility_sample if cue.visibility_sample != null else cue.position
			if _visible(pose, sample) and _visible_direction(pose, cue):
				view.cues.append(cue)
		for at: RealmSweep.Point in other.orbit.positions():
			if _visible(pose, at):
				var cue := StarterCombat.Cue.new()
				cue.id = SpinningBlade.ID
				cue.position = at
				cue.reach = other.orbit.blade_radius()
				cue.impact = next_tick() - 1
				cue.ends = next_tick() - 1
				view.cues.append(cue)
		for cue: StarterCombat.Cue in other.orbit.echo_cues():
			if _visible(pose, cue.position) and _visible_direction(pose, cue):
				view.cues.append(cue)
		var shard := other.shard.position()
		if _visible(pose, shard):
			var cue := StarterCombat.Cue.new()
			cue.id = RicochetShard.FAMILY
			cue.position = shard
			cue.heading = other.shard.heading()
			cue.reach = RicochetShard.RADIUS
			cue.impact = view.tick
			cue.ends = view.tick
			view.cues.append(cue)
		var splinter := other.shard.splinter_position()
		if _visible(pose, splinter):
			var cue := StarterCombat.Cue.new()
			cue.id = RicochetShard.SPLINTER
			cue.position = splinter
			cue.heading = other.shard.splinter_heading()
			cue.reach = RicochetShard.RADIUS
			cue.impact = view.tick
			cue.ends = view.tick
			view.cues.append(cue)
		_append_visible(view.familiars, pose, [other.familiar.position()])
		_append_visible(view.darts, pose, other.familiar.dart_positions())
		_append_visible(view.lances, pose, [other.lance.position()])
		var bolt_echoes := other.lance.echo_cues(view.tick)
		bolt_echoes.append_array(other.familiar.echo_cues(view.tick))
		bolt_echoes.append_array(other.shard.echo_cues(view.tick))
		for echo_cue: StarterCombat.Cue in bolt_echoes:
			if _visible(pose, echo_cue.position):
				view.cues.append(echo_cue)
		_append_visible(view.mines, pose, other.mines.positions())
		var link := other.tether.visible_segment()
		if link.size() == 2 and _visible(pose, link[0]) and _visible(pose, link[1]):
			view.tethers.append(link)
		for cue: StarterCombat.Cue in other.tether.echo_cues():
			var end := RealmSweep.Point.new(cue.position.x + cue.heading.x * cue.reach,
				cue.position.y + cue.heading.y * cue.reach)
			if _visible(pose, cue.position) and _visible(pose, end):
				view.cues.append(cue)
	if _objects != null:
		if _visible(pose, _reliquary_clue):
			view.cues.append(_object_cue(WorldObjectField.CACHE_CLUE_CUE, _reliquary_clue, CLUE_PICK, view.tick))
		for object: PlayerTargeting.Candidate in _objects.attack_candidates(WorldObjectProfile.ALL_DAMAGE):
			if _visible(pose, object.position, object.id):
				view.cues.append(_object_cue(WorldObjectField.OBJECT_CUE, object.position, object.pick_radius, view.tick))
		for stock: RealmSweep.Point in _objects.released_currency_positions():
			if _visible(pose, stock):
				view.cues.append(_object_cue(WorldObjectField.CURRENCY_CUE, stock, 4.0, view.tick))
	return view


static func _total_barrier(actor: CombatantState) -> Quantity:
	var total := Quantity.from_count(0)
	for barrier: CombatantState.Barrier in actor.barriers:
		total = total.add(barrier.pool.amount)
	return total


func _fighter(id: StringName, enemy: bool) -> Fighter:
	var actor := _kernel.actor_vitals(id)
	var fighter := Fighter.new()
	fighter.id = id
	fighter.at = _geometry.circle_center(id, 0)
	fighter.radius = _geometry.circle_radius(id, 0)
	fighter.hp = actor.hp
	fighter.maximum = actor.maximum
	fighter.enemy = enemy
	fighter.chilled = _kernel.is_chilled(id, _party.closed_tick)
	return fighter


func _append_visible(output: Array[RealmSweep.Point], from: RealmSweep.Point, points: Array[RealmSweep.Point]) -> void:
	for at: RealmSweep.Point in points:
		if _visible(from, at):
			output.append(at)


func _visible_direction(from: RealmSweep.Point, cue: StarterCombat.Cue) -> bool:
	if cue.id not in [&"W09", StarterCombatRules.HARMONIC_BURST, &"R02.lightning", &"RP02.blood_wake",
			&"RP03.storm_relay", StarterWeapon.WHIP_RETRACTION, StarterCombatRules.CONDUCTIVE_RIME, SpinningBlade.ECHO_CUE]:
		return true
	var reach := cue.reach - cue.radius if cue.id == &"W09" else cue.reach
	var end := RealmSweep.Point.new(cue.position.x + cue.heading.x * reach,
		cue.position.y + cue.heading.y * reach)
	return _visible(from, end)


static func _object_cue(id: StringName, at: RealmSweep.Point, radius: float, tick: int) -> StarterCombat.Cue:
	var result := StarterCombat.Cue.new()
	result.id = id
	result.position = at
	result.reach = radius
	result.impact = tick
	result.ends = tick
	return result


func _visible(from: RealmSweep.Point, at: RealmSweep.Point, except_entity: StringName = &"") -> bool:
	if from == null or at == null or (from.x - at.x) ** 2 + (from.y - at.y) ** 2 > SIGHT ** 2:
		return false
	var sight := _geometry.certify_frozen_path(_geometry.realm_id, from, at, 0.0, WorldExploration.BLOCKER, except_entity)
	return sight != null and sight.contacts.is_empty() and sight.unresolved.is_empty()
