class_name Campfire
extends Node3D
## The island's one campfire: its fuel burns down every second and its light radius follows the fuel. Its light is
## the safe zone (light slot 0 of the flat shader). Logs fed to it raise the fuel; stones go on the camp's pile.

signal fed(fuel_added: float)
signal went_out
signal stone_added(total: int)

const SLOT := 0

@export var stone_material: ShaderMaterial

var max_fuel := 100.0
var fuel := 100.0
## Fuel burned per second.
var burn := 0.55
## Multiplies the burn (an upgrade lowers it).
var burn_scale := 1.0
## The weather's share of the burn (a storm raises it), and the wind the flames lean with (x, z).
var weather_burn := 1.0
var wind := Vector2.ZERO
var lit := true
var stones := 0
## The radius drawn and used for safety, eased toward target_radius() so a feed shows the light growing.
var light_radius := 11.0
var max_radius := 11.0
var min_radius := 2.6

var _flare := 0.0

@onready var _flames: Node3D = $Flames
@onready var _sparks: GPUParticles3D = $Sparks
@onready var _pile: Node3D = $StonePile
@onready var _crackle: AudioStreamPlayer3D = $Crackle
@onready var _warning: AudioStreamPlayer = $LowWarning

## Below this share of the fuel the fire counts as low.
const LOW := 0.25
var _t := 0.0


func setup(t: NightTuning, start_fuel: float) -> void:
	max_fuel = t.fire_max_fuel
	fuel = clampf(start_fuel, 0.0, max_fuel)
	burn = t.fire_burn
	max_radius = t.light_max_radius
	min_radius = t.light_min_radius
	lit = fuel > 0.0
	light_radius = target_radius()
	_update_light()


func target_radius() -> float:
	if not lit or fuel <= 0.0:
		return 0.0
	return min_radius + (max_radius - min_radius) * sqrt(fuel / max_fuel)


func fuel_ratio() -> float:
	return clampf(fuel / max_fuel, 0.0, 1.0)


func _process(delta: float) -> void:
	if lit:
		fuel -= burn * burn_scale * weather_burn * delta
		if fuel <= 0.0:
			fuel = 0.0
			lit = false
			went_out.emit()
	light_radius = lerpf(light_radius, target_radius(), 1.0 - exp(-3.0 * delta))
	if not lit:
		light_radius = move_toward(light_radius, 0.0, 6.0 * delta)
	_flare = move_toward(_flare, 0.0, delta * 1.6)
	var size := 0.0
	_t += delta
	var low := lit and fuel_ratio() < LOW
	if lit:
		size = 0.35 + 0.65 * sqrt(fuel_ratio()) + _flare * 0.6
		# A low fire gutters: the flames dip and catch again, deeper as the fuel runs out.
		if low:
			var depth := 1.0 - fuel_ratio() / LOW
			size *= 1.0 - (0.25 + 0.35 * depth) * maxf(sin(_t * 7.0) * sin(_t * 2.3), 0.0)
	# The warning beat: starts at a quarter of the fuel, louder and quicker toward empty.
	if low and not _warning.playing:
		_warning.play()
	elif not low and _warning.playing:
		_warning.stop()
	if low:
		var d := 1.0 - fuel_ratio() / LOW
		_warning.volume_db = lerpf(-14.0, -2.0, d)
		_warning.pitch_scale = lerpf(0.9, 1.35, d)
	_flames.scale = _flames.scale.lerp(Vector3.ONE * maxf(size, 0.001), 1.0 - exp(-10.0 * delta))
	_flames.visible = size > 0.01
	_flames.rotation = Vector3(wind.y * 0.6, 0.0, -wind.x * 0.6)
	(_sparks.process_material as ParticleProcessMaterial).gravity = Vector3(wind.x * 7.0, -0.6, wind.y * 7.0)
	_sparks.emitting = lit
	# The crackle follows the flames: quieter as the fire shrinks, silent when it is out.
	_crackle.volume_db = linear_to_db(maxf(size, 0.001)) + 8.0
	if not lit and _crackle.playing:
		_crackle.stop()
	_update_light()


func _update_light() -> void:
	var p := global_position
	RenderingServer.global_shader_parameter_set("light_0", Vector4(p.x, p.y + 0.4, p.z, light_radius))


## Puts fuel into the fire; returns what it took (a full fire takes less).
func feed(amount: float) -> float:
	if not lit:
		return 0.0
	var before := fuel
	fuel = minf(max_fuel, fuel + amount)
	_flare = 1.0
	_sparks.restart()
	fed.emit(fuel - before)
	return fuel - before


## Takes fuel out (lighting a brand); never puts the fire out.
func take(amount: float) -> bool:
	if not lit or fuel <= amount + 1.0:
		return false
	fuel -= amount
	return true


func add_stone() -> void:
	stones += 1
	var s := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.radius = 0.22
	mesh.height = 0.3
	s.mesh = mesh
	s.material_override = stone_material
	var k := stones - 1
	var layer := k / 6
	var a := (k % 6) * TAU / 6.0 + layer * 0.5
	s.position = Vector3(cos(a) * 0.35, 0.12 + layer * 0.22, sin(a) * 0.35)
	_pile.add_child(s)
	stone_added.emit(stones)


## Stones taken off the camp's pile (crafting): the top ones go first.
func spend_stones(n: int) -> void:
	n = mini(n, stones)
	for k in n:
		var top := _pile.get_child(_pile.get_child_count() - 1)
		_pile.remove_child(top)
		top.queue_free()
	stones -= n
	stone_added.emit(stones)


var is_hearth := false


## Rebuilt as a stone hearth: a tall ring of stones that shelters the fire, which then burns slower.
func make_hearth(burn_share: float) -> void:
	is_hearth = true
	burn_scale = burn_share
	_flare = 1.0
	var h := $Hearth as Node3D
	h.visible = true
	h.scale = Vector3(1.0, 0.1, 1.0)
	create_tween().tween_property(h, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## True when the point is inside the fire's light (the safe zone), with `margin` metres added to the radius.
func is_lit_at(p: Vector3, margin := 0.0) -> bool:
	if light_radius <= 0.05:
		return false
	var g := global_position
	return Vector2(p.x - g.x, p.z - g.z).length() < light_radius + margin
