class_name Wall
extends StaticBody3D
## A wall segment of stacked stones: solid to the keeper and to the creatures, a barrier the keeper raises across a
## path into the camp.


func _ready() -> void:
	add_to_group("walls")


var broken := false


## Broken through by a brute: the stones tumble apart and sink, and the way is open.
func crumble(from: Vector3) -> void:
	if broken:
		return
	broken = true
	remove_from_group("walls")
	($Shape as CollisionShape3D).set_deferred("disabled", true)
	var stones := $Stones as Node3D
	var push := global_position - from
	push.y = 0.0
	push = push.normalized() if push.length() > 0.01 else Vector3.FORWARD
	var tw := create_tween().set_parallel(true)
	var k := 0
	for c in stones.get_children():
		var n := c as Node3D
		var out := push * (0.6 + 0.25 * k) + Vector3(0.0, -0.15 * k, 0.0)
		tw.tween_property(n, "position", n.position + out - Vector3.UP * 0.2, 0.45).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "rotation", n.rotation + Vector3(0.8, 0.3 * k, 0.5), 0.45)
		k += 1
	tw.chain().tween_property(stones, "position:y", -0.6, 1.5).set_delay(2.0)
	tw.chain().tween_callback(queue_free)


## Raised: the stones settle into place from above.
func raise() -> void:
	var stones := $Stones as Node3D
	stones.position.y = 1.2
	stones.scale = Vector3(1.0, 0.4, 1.0)
	var tw := create_tween()
	tw.tween_property(stones, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(stones, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
