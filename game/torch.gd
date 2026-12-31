class_name Torch
extends Node3D
## A torch planted out on the island: a lit ring the creatures will not enter, with fuel of its own that burns down
## (faster the further it stands from the campfire) until it goes dark. Its light is one of the flat shader's light
## slots, which the night hands out.

signal went_dark(torch: Torch)

var night: Night
## Seconds of burning left at the base rate.
var fuel := 70.0
var max_fuel := 70.0
var max_radius := 4.2
var min_radius := 1.6
## How much faster than the base rate it burns (1 at the campfire, more further out).
var burn_scale := 1.0
var lit := true
var slot := -1
var light_radius := 0.0

var _t := 0.0

@onready var _flames: Node3D = $Head/Flames
@onready var _sparks: GPUParticles3D = $Head/Sparks
@onready var _head: Node3D = $Head


func _ready() -> void:
	add_to_group("torches")


func setup(n: Night, t: NightTuning, start_fuel := -1.0) -> void:
	night = n
	max_fuel = t.torch_seconds
	fuel = max_fuel if start_fuel < 0.0 else clampf(start_fuel, 0.0, max_fuel)
	max_radius = t.torch_radius
	var d := Vector2(global_position.x - n.fire.global_position.x, global_position.z - n.fire.global_position.z).length()
	burn_scale = 1.0 + d / maxf(t.torch_distance_burn, 1.0)
	slot = n.claim_light_slot()
	lit = fuel > 0.0 and slot >= 0
	light_radius = 0.0
	# Planted: it pops up out of the ground.
	scale = Vector3(1.0, 0.2, 1.0)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func target_radius() -> float:
	if not lit:
		return 0.0
	return min_radius + (max_radius - min_radius) * sqrt(fuel / max_fuel)


func _process(delta: float) -> void:
	_t += delta
	if lit:
		fuel -= burn_scale * delta
		if fuel <= 0.0:
			go_dark()
	light_radius = lerpf(light_radius, target_radius(), 1.0 - exp(-4.0 * delta))
	if not lit:
		light_radius = move_toward(light_radius, 0.0, 4.0 * delta)
	var size := 0.0
	if lit:
		size = 0.45 + 0.55 * sqrt(fuel / max_fuel)
	_flames.scale = Vector3.ONE * maxf(size, 0.001)
	_flames.visible = lit
	_sparks.emitting = lit
	if slot >= 0:
		var p := _head.global_position
		RenderingServer.global_shader_parameter_set("light_%d" % slot, Vector4(p.x, p.y - 1.0, p.z, light_radius))
		if not lit and light_radius <= 0.01:
			night.release_light_slot(slot)
			slot = -1


## Out of fuel, or put out: the flame dies and the ring goes.
func go_dark() -> void:
	if not lit:
		return
	lit = false
	fuel = 0.0
	went_dark.emit(self)


## True when the point is inside the torch's lit ring, with `margin` metres added.
func is_lit_at(p: Vector3, margin := 0.0) -> bool:
	if light_radius <= 0.05:
		return false
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < light_radius + margin
