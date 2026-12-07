class_name UnifiedOffensive
extends RefCounted
## One personal discovery from three original sources on one elite life.

const CONTACT_WINDOW := 42
const REQUIRED_SOURCES := 3

class Contact:
	var expires: CombatInstant
	var receipt: Array

class TargetWindow:
	var context: Array
	var latest: CombatInstant
	var sources: Dictionary[StringName, Contact] = {}

var _owner: StringName
var _weapon: StringName
var _targets: Dictionary[StringName, TargetWindow] = {}
var _qualified := false


func _init(owner: StringName, weapon: StringName) -> void:
	_owner = owner
	_weapon = weapon


func observe(hit: CombatKernel.Hit, now: CombatInstant, owner: CombatKernel.ActorVitals,
		target: CombatKernel.ActorVitals) -> Dictionary:
	if (_qualified or now == null or owner == null or target == null or owner.realm != target.realm
			or hit.source != _owner or hit.source_life != owner.life or hit.target_life != target.life
			or not CombatConvergence.is_original_source(hit, _weapon) or hit.origin.owner != _owner
			or hit.origin.provenance != CombatOrigin.Provenance.SEAT or not hit.origin.valid_for(now)):
		return {}
	var context := [owner.realm, owner.life, owner.realm_visit, target.life, target.realm_visit]
	var window: TargetWindow = _targets.get(hit.target)
	if window == null or window.context != context:
		window = TargetWindow.new()
		window.context = context
		_targets[hit.target] = window
	if window.latest != null and window.latest.order_against(now) not in [
			RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
		return {}
	var expires := now.after_ticks(CONTACT_WINDOW)
	if expires == null:
		return {}
	for family: StringName in window.sources.keys():
		if now.order_against(window.sources[family].expires) not in [
				RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
			window.sources.erase(family)
	var contact := Contact.new()
	contact.expires = expires
	contact.receipt = [hit.family, hit.origin.source_slot, hit.origin.activation, now.tick]
	window.sources[hit.family] = contact
	window.latest = now
	if window.sources.size() < REQUIRED_SOURCES:
		if hit.eliminated:
			_targets.erase(hit.target)
		return {}
	var families := window.sources.keys()
	families.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var sources: Array[Array] = []
	for family: StringName in families:
		sources.append(window.sources[family].receipt)
	_qualified = true
	_targets.clear()
	return {"discovery": CombatConvergence.ID, "owner": _owner, "target": hit.target,
		"realm": target.realm, "target_life": target.life, "target_visit": target.realm_visit,
		"owner_life": owner.life, "owner_visit": owner.realm_visit, "sources": sources}
