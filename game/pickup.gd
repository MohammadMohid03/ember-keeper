class_name Pickup
extends Node3D
## A log or a stone lying on the island, waiting to be gathered. A small cream glint turns above it so it can be
## found in the dark.

@export_enum("wood", "stone") var kind := "wood"

var taken := false
## True while this is the piece GATHER would take: a cream ring shows under it.
var marked := false

@onready var _glint: Node3D = $Glint
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("pickups")
	rotation.y = randf() * TAU
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.74
	torus.rings = 16
	torus.ring_segments = 3
	_ring.mesh = torus
	_ring.material_override = _glint.get_surface_override_material(0)
	_ring.position.y = 0.05
	_ring.visible = false
	add_child(_ring)


func set_marked(on: bool) -> void:
	if on == marked:
		return
	marked = on
	_ring.visible = on
	if on:
		_ring.scale = Vector3.ONE * 1.4
		create_tween().tween_property(_ring, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	_glint.rotate_y(delta * 2.0)
	_glint.position.y = 0.75 + sin(_t * 3.0 + position.x) * 0.08
	if marked:
		_ring.rotate_y(delta * 1.2)


## Taken into the keeper's arms: a quick hop and gone.
func collect() -> void:
	taken = true
	set_marked(false)
	remove_from_group("pickups")
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y + 0.8, 0.12).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "scale", Vector3.ONE * 0.2, 0.15)
	tw.tween_callback(queue_free)


## Washed up from the sea: slides in from offshore.
func wash_in(from: Vector3) -> void:
	var to := position
	position = from
	var tw := create_tween()
	tw.tween_property(self, "position", to, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
