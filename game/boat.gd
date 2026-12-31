class_name Boat
extends Node3D
## The lighthouse keeper's boat. After the last night it sets out from the lighthouse at dawn and sails in to the
## island's shore, its lantern lit: the light she kept was what he steered by.

signal arrived

var sailing := false
var _t := 0.0


func _ready() -> void:
	visible = false


## Sail from `from` to `to` (both on the water) over `seconds`, bobbing.
func sail(from: Vector3, to: Vector3, seconds := 9.0) -> void:
	visible = true
	sailing = true
	global_position = from
	look_at(Vector3(to.x, from.y, to.z), Vector3.UP)
	var tw := create_tween()
	tw.tween_property(self, "global_position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		sailing = false
		arrived.emit())


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	$Hull.rotation.z = sin(_t * 1.4) * 0.06
	$Hull.position.y = sin(_t * 1.1) * 0.12
