extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Uses the ordinary room and its signed award transport across cold role reversal.

const Commit := ProfileStore.CommitResult
const CURRENCY := ProfileShop.COMMON
const DISCOVERY := "W04"
const ORIGINAL_ISSUER := "alice"
const RECIPIENT := "bob"
const COIN_SOURCE := "fixture/room-currency"
const DISCOVERY_SOURCE := "fixture/room-discovery"

var _phase: String
var _original_run: String
var _coin_key: String
var _discovery_key: String
var _seeded := false
var _reported := false


func _ready() -> void:
	_phase = OS.get_environment("AGIP_ROOM_RECONCILIATION_PHASE")
	_original_run = OS.get_environment("AGIP_ROOM_ORIGINAL_RUN")
	_coin_key = OS.get_environment("AGIP_ROOM_COIN_KEY")
	_discovery_key = OS.get_environment("AGIP_ROOM_DISCOVERY_KEY")
	super._ready()


func _is_connected() -> bool:
	if not super._is_connected():
		return false
	var store: ProfileStore = _app._profile
	if _phase == "original":
		_original_run = String(_panel.ready_binding().run_id)
		if _role == "guest":
			return _amount(CURRENCY) == 17 and _amount("discovery/" + DISCOVERY) == 0
		if not _seeded:
			_coin_key = _issue(COIN_SOURCE, ProfileGrant.Kind.CURRENCY, CURRENCY, 17, 1)
			_seeded = true
		return not _coin_key.is_empty() and store.lookup("ack/" + _coin_key).status == Commit.COMMITTED
	if _phase not in ["reversed", "repeat"] or String(_panel.ready_binding().run_id) == _original_run:
		return false
	if store.identity() == ORIGINAL_ISSUER:
		return (store.lookup("ack/" + _coin_key).status == Commit.COMMITTED
			and store.lookup("ack/" + _discovery_key).status == Commit.COMMITTED and store.pending_grants().is_empty())
	return (_amount(CURRENCY) == 17 and _amount("discovery/" + DISCOVERY) == 1
		and store.lookup("apply/" + _coin_key).status == Commit.COMMITTED
		and store.lookup("apply/" + _discovery_key).status == Commit.COMMITTED)


func _back_at_preparation() -> bool:
	if not super._back_at_preparation():
		return false
	if _reported:
		return true
	var store: ProfileStore = _app._profile
	if _phase == "original" and _role == "host":
		_discovery_key = _issue(DISCOVERY_SOURCE, ProfileGrant.Kind.DISCOVERY, DISCOVERY, 1, 2)
		if _discovery_key.is_empty() or store.grant(_discovery_key).get("body") == null:
			return false
	var expected_balance := 17 if store.identity() == RECIPIENT else 0
	var status: Label = _app.get_node("%ProfileStatus")
	if not status.text.contains("Common currency %d" % expected_balance):
		return false
	var prefix := "ack/" if store.identity() == ORIGINAL_ISSUER else "apply/"
	var coin := store.lookup(prefix + _coin_key) if not _coin_key.is_empty() else null
	var discovery := store.lookup(prefix + _discovery_key) if not _discovery_key.is_empty() else null
	_reported = true
	print("WP23_ROOM_RECONCILIATION ", JSON.stringify({"phase": _phase, "role": _role,
		"profile": store.identity(), "original_run": _original_run, "coin_key": _coin_key,
		"discovery_key": _discovery_key, "common": _amount(CURRENCY),
		"discovered": _amount("discovery/" + DISCOVERY), "pending": store.pending_grants().size(),
		"coin_generation": coin.generation if coin != null else 0,
		"discovery_generation": discovery.generation if discovery != null else 0}))
	return true


func _amount(account: String) -> int:
	var value: Quantity = _app._profile.balance(account)
	return int(value.native_at_scale(0)) if value != null else -1


func _issue(source: String, kind: ProfileGrant.Kind, award: String, amount: int, tick: int) -> String:
	var store: ProfileStore = _app._profile
	var binding := store.grant_binding(_original_run, RECIPIENT)
	if binding == null:
		return ""
	var key: CryptoKey = _app._local_identity.signing_key()
	var entitlement := ProfileGrantSettlement.Entitlement.new()
	entitlement.binding = binding
	entitlement.occurrence = source
	entitlement.kind = kind
	entitlement.award = award
	entitlement.amount = Quantity.from_count(amount)
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = binding.run
	frontier.epoch = 1
	frontier.tick = tick
	frontier.image = var_to_bytes([source, tick])
	var signed := ProfileGrant.sign_authorization(binding, key, source, kind, award, entitlement.amount)
	var grant := ProfileGrant.open_authorization(signed, binding)
	if grant == null:
		return ""
	var receipt := ProfileGrantSettlement.issue(store, key, [entitlement], frontier)
	return grant.key if receipt.status in [Commit.COMMITTED, Commit.DUPLICATE] else ""
