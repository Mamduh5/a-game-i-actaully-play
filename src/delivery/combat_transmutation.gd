class_name CombatTransmutation
extends RefCounted
## A paid H08 field and its life-scoped Catalyst Marks. The kernel copies the
## state with the rest of the group before applying a due pulse.

const ID := &"H08.transmutation"
const MARK := &"H08.catalyst_mark"
const RADIUS := 48.0
const REACH := 96.0
const PERIOD := 30
const LIFETIME := 120
const COOLDOWN := 360
const ISOLATED_DAMAGE := 8
const TRANSFER_SHARE := 5000
const COPIED_BURN := 1
const COPIED_CHILL := 2

var action: CombatAction
var realm: StringName
var center: RealmSweep.Point
var hostiles: int
var ends: int
var resonance_visit := -1
var cadence: CombatDeliverySchedule
var marks: Dictionary[StringName, Array] = {}


func copy() -> CombatTransmutation:
	var result := CombatTransmutation.new()
	result.action = action
	result.realm = realm
	result.center = center
	result.hostiles = hostiles
	result.ends = ends
	result.resonance_visit = resonance_visit
	result.cadence = cadence.copy()
	result.marks = marks.duplicate(true)
	return result


func mark(actor: CombatantState) -> void:
	if not marks.has(actor.id) or marks[actor.id][0] != actor.life:
		marks[actor.id] = [actor.life, 0]


func received(actor: CombatantState, kind: int) -> bool:
	return (int(marks[actor.id][1]) & kind) != 0


func remember_transfer(actor: CombatantState, kind: int) -> void:
	marks[actor.id][1] = int(marks[actor.id][1]) | kind
