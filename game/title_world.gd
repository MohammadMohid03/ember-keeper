class_name TitleWorld
extends Node3D
## Behind the title: the real island at night, the campfire burning with the keeper beside it, the lighthouse turning
## across the water, and a camera that drifts slowly round them. Nothing here is played.

const KEEPER := preload("res://scenes/Keeper.tscn")
const TUNING := preload("res://tuning/scenario_1.tres")

var _t := 0.0
var _figure: KeeperFigure
var _none: Array[String] = []

@onready var _island: Island = $Island
@onready var _fire: Campfire = $Campfire
@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for k in 8:
		RenderingServer.global_shader_parameter_set("light_%d" % k, Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("dawn", 0.0)
	RenderingServer.global_shader_parameter_set("storm", 0.0)
	RenderingServer.global_shader_parameter_set("storm_flash", 0.0)
	RenderingServer.global_shader_parameter_set("fog_far", 150.0)
	_fire.global_position = _island.ground_at(0.0, 0.0)
	_fire.setup(TUNING, TUNING.fire_max_fuel * 0.6)
	_fire.burn = 0.0
	# Only the keeper's figure stands here, not the playable keeper.
	var k := KEEPER.instantiate()
	_figure = k.get_node("Figure") as KeeperFigure
	k.remove_child(_figure)
	k.free()
	add_child(_figure)
	_figure.global_position = _island.ground_at(1.9, 0.9)
	_figure.rotation.y = 0.75
	_place_camera()


func _process(delta: float) -> void:
	_t += delta
	_figure.animate(delta, 0.0, _none, false)
	_place_camera()


func _place_camera() -> void:
	var a := 0.12 + sin(_t * 0.11) * 0.16
	var eye := Vector3(sin(a) * 9.5, 0.0, cos(a) * 9.5)
	eye.y = _island.height_at(0.0, 0.0) + 2.5 + sin(_t * 0.17) * 0.2
	# Aim left of the fire, so it burns in the right half, clear of the menu.
	var side := Vector3(cos(a), 0.0, -sin(a))
	_camera.look_at_from_position(eye, _fire.global_position + Vector3.UP * 1.9 - side * 2.9)
