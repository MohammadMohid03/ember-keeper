class_name WorkPile
extends StaticBody3D
## A fallen tree or a boulder: it takes several GATHER taps to work a piece off it (a log from a tree, a stone from a
## boulder), fewer with the right tool. Each tap shakes it and knocks chips off; when its work is done a piece drops
## beside it as a loose Pickup and the count starts again. It has a few pieces in it before it is spent.

signal worked(pile: WorkPile, done: bool)

@export_enum("wood", "stone") var kind := "wood"
## Pieces left in it.
@export var pieces := 3

## Taps put into the current piece.
var progress := 0
var _shake := 0.0

@onready var _body: Node3D = $Body


func _ready() -> void:
	add_to_group("work_piles")


## Taps it takes to work one piece off, with or without the right tool.
func taps_needed(with_tool: bool, t: NightTuning) -> int:
	if kind == "wood":
		return t.chop_taps_axe if with_tool else t.chop_taps
	return t.break_taps_pick if with_tool else t.break_taps


## One tap of work. Returns true when a piece came off.
func work(with_tool: bool, t: NightTuning) -> bool:
	if pieces <= 0:
		return false
	progress += 1
	_shake = 1.0
	var done := progress >= taps_needed(with_tool, t)
	if done:
		progress = 0
		pieces -= 1
	worked.emit(self, done)
	if pieces <= 0:
		remove_from_group("work_piles")
		var tw := create_tween()
		tw.tween_property(_body, "scale", Vector3(1.0, 0.35, 1.0), 0.4).set_ease(Tween.EASE_IN)
	return done


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	_body.rotation.z = sin(_shake * 30.0) * 0.05 * _shake
