class_name RunIntent
extends RefCounted
## An input adapter supplies the envelope. Its claimed seat is checked separately.

var run_id: StringName
var epoch: int
var realm_id: StringName
var seat_id: StringName
var tick: int
var sequence: int
var action: StringName
var command: PlayerCommand
var reliable := false


func _init(
		p_run_id: StringName,
		p_epoch: int,
		p_realm_id: StringName,
		p_seat_id: StringName,
		p_tick: int,
		p_sequence: int,
		p_action: StringName,
		p_command: PlayerCommand = null
) -> void:
	run_id = p_run_id
	epoch = p_epoch
	realm_id = p_realm_id
	seat_id = p_seat_id
	tick = p_tick
	sequence = p_sequence
	action = p_action
	command = p_command.copy() if p_command != null else null


func copy() -> RunIntent:
	var result := RunIntent.new(run_id, epoch, realm_id, seat_id, tick, sequence, action, command)
	result.reliable = reliable
	return result


func receipt() -> Dictionary:
	var facts := {"realm": realm_id, "seat": seat_id, "sequence": sequence, "action": action}
	if reliable:
		facts["reliable"] = true
	if command != null:
		facts["point"] = [command.x, command.y]
	return facts


## Decode a closed receipt using its original tick context. The receiving
## authority still owns admission, including the bound seat and watermarks.
static func from_receipt(run: StringName, epoch: int, tick: int, value: Variant) -> RunIntent:
	if run.is_empty() or epoch < 1 or tick < 1 or not value is Dictionary:
		return null
	var facts: Dictionary = value
	if (facts.size() < 4 or facts.size() > 6 or not facts.get("realm") is StringName
			or not facts.get("seat") is StringName or not facts.get("action") is StringName
			or not facts.get("sequence") is int):
		return null
	var realm: StringName = facts["realm"]
	var seat: StringName = facts["seat"]
	var action: StringName = facts["action"]
	var sequence: int = facts["sequence"]
	var on_reliable: Variant = facts.get("reliable", false)
	if realm.is_empty() or seat.is_empty() or action.is_empty() or sequence < 1 or not on_reliable is bool:
		return null
	var command: PlayerCommand
	if facts.has("point"):
		var point: Variant = facts["point"]
		if not point is Array or point.size() != 2 or not point[0] is float or not point[1] is float:
			return null
		command = PlayerCommand.new(action, point[0], point[1])
	var intent := RunIntent.new(run, epoch, realm, seat, tick, sequence, action, command)
	intent.reliable = on_reliable
	return intent if intent.valid_payload() and intent.receipt() == facts else null


func valid_payload() -> bool:
	if reliable and action not in PlayerCommand.RELIABLE_ACTIONS:
		return false
	if action in PlayerCommand.ACTIONS:
		return command != null and command.action == action and command.valid()
	return command == null


func matches_payload(other: RunIntent) -> bool:
	if action != other.action:
		return false
	return other.command == null if command == null else command.matches(other.command)
