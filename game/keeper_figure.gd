class_name KeeperFigure
extends Node3D
## The ferry keeper's built figure (boots, legs, long coat, arms, scarf, head and cap) and its code-driven poses:
## a walk whose stride follows the speed, arms out in front while carrying, the brand held high, a stagger when hurt.

## A foot came down.
signal stepped

@export var wood_material: ShaderMaterial
@export var stone_material: ShaderMaterial

var _phase := 0.0
var _hurt := 0.0
var _stack_count := -1

@onready var _hips: Node3D = $Hips
@onready var _body: Node3D = $Body
@onready var _leg_l: Node3D = $Hips/LegL
@onready var _leg_r: Node3D = $Hips/LegR
@onready var _arm_l: Node3D = $Body/ArmL
@onready var _arm_r: Node3D = $Body/ArmR
@onready var _head: Node3D = $Body/Head
@onready var _stack: Node3D = $Body/Stack
@onready var _brand: Node3D = $Body/ArmR/Brand
@onready var _scarf_tail: Node3D = $Body/ScarfTail


## speed: metres per second over the ground; carried: the pieces in the arms, bottom first.
func animate(delta: float, speed: float, carried: Array[String], brand: bool) -> void:
	var stride := clampf(speed / 4.6, 0.0, 1.2)
	var before := sin(_phase)
	_phase += delta * (2.0 + speed * 2.1)
	if stride > 0.25 and signf(sin(_phase)) != signf(before):
		stepped.emit()
	var swing := sin(_phase) * 0.65 * stride
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	var bob := absf(cos(_phase)) * 0.06 * stride
	_body.position.y = 0.92 + bob
	_hips.position.y = 0.92 + bob * 0.6
	_body.rotation.x = -0.08 * stride - _hurt * 0.4
	var carrying := not carried.is_empty()
	# Positive x turns an arm forward (the figure faces -Z).
	var arm_l_target := 1.25 if carrying else -swing * 0.8
	var arm_r_target := 1.25 if carrying else swing * 0.8
	if brand:
		arm_r_target = 2.3 if not carrying else 1.6
	_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, arm_l_target, 1.0 - exp(-12.0 * delta))
	_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, arm_r_target, 1.0 - exp(-12.0 * delta))
	_head.rotation.x = -0.08 * stride
	_scarf_tail.rotation.x = 0.25 + stride * 0.5 + sin(_phase * 0.5) * 0.1
	_brand.visible = brand
	_hurt = move_toward(_hurt, 0.0, delta * 3.0)
	if carried.size() != _stack_count:
		_rebuild_stack(carried)


func stagger() -> void:
	_hurt = 1.0


## The crafted tools, slung on her back.
func show_tools(axe: bool, pick: bool) -> void:
	for pair in [[$Body/Tools/Axe, axe], [$Body/Tools/Pick, pick]]:
		var n := pair[0] as Node3D
		var on: bool = pair[1]
		if on and not n.visible:
			n.visible = true
			n.scale = Vector3.ONE * 0.3
			create_tween().tween_property(n, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif not on:
			n.visible = false


## A chop or a strike: the right arm swings down and back.
func swing() -> void:
	_arm_r.rotation.x = 2.4
	_body.rotation.x = -0.35


func _rebuild_stack(carried: Array[String]) -> void:
	_stack_count = carried.size()
	for c in _stack.get_children():
		c.queue_free()
	var y := 0.0
	for k in carried.size():
		var mi := MeshInstance3D.new()
		if carried[k] == "wood":
			var m := CylinderMesh.new()
			m.top_radius = 0.11
			m.bottom_radius = 0.12
			m.height = 0.8
			m.radial_segments = 7
			m.rings = 0
			mi.mesh = m
			mi.material_override = wood_material
			mi.rotation = Vector3(0.0, 0.0, PI * 0.5)
			mi.position = Vector3(0.0, y + 0.11, 0.0)
			y += 0.22
		else:
			var s := SphereMesh.new()
			s.radius = 0.2
			s.height = 0.3
			s.radial_segments = 6
			s.rings = 3
			mi.mesh = s
			mi.material_override = stone_material
			mi.position = Vector3(0.0, y + 0.15, 0.0)
			y += 0.28
		_stack.add_child(mi)
		# The new piece pops in.
		if k == carried.size() - 1:
			mi.scale = Vector3.ONE * 0.4
			create_tween().tween_property(mi, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
