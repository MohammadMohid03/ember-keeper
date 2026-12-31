class_name FollowCamera
extends Node3D
## The third-person camera: it follows the keeper from behind and above on a spring arm that shortens against rocks
## and slopes, and turns when the player drags on the right half of the screen. Every move is eased:
## nothing snaps, so it stays comfortable to watch.

@export var target_path: NodePath
@export var height := 1.6
## Radians per pixel of drag at look speed 1.
@export var sensitivity := 0.0042

var yaw := 0.0
var pitch := -0.42
var _yaw_now := 0.0
var _pitch_now := -0.42
var _target: Keeper

@onready var _yaw_node: Node3D = $Yaw
@onready var _pitch_node: Node3D = $Yaw/Pitch


func _ready() -> void:
	top_level = true
	_target = get_node(target_path) as Keeper
	GameSettings.ensure_loaded()
	if _target != null:
		global_position = _target.global_position + Vector3.UP * height
	_yaw_now = yaw
	_pitch_now = pitch


## A drag on the look pad, in screen pixels.
func add_look(drag: Vector2) -> void:
	var s := sensitivity * GameSettings.look_speed
	yaw -= drag.x * s
	pitch = clampf(pitch - drag.y * s * 0.7, -1.05, -0.12)


func _process(delta: float) -> void:
	if _target == null:
		return
	var want := _target.global_position + Vector3.UP * height
	global_position = global_position.lerp(want, 1.0 - exp(-7.0 * delta))
	_yaw_now = lerp_angle(_yaw_now, yaw, 1.0 - exp(-12.0 * delta))
	_pitch_now = lerpf(_pitch_now, pitch, 1.0 - exp(-12.0 * delta))
	_yaw_node.rotation.y = _yaw_now
	_pitch_node.rotation.x = _pitch_now
	_target.camera_yaw = _yaw_now
