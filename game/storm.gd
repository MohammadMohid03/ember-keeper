class_name Storm
extends Node3D
## A night's storms. Each is announced by a rising wind, then blows over the camp from one side: rain drives with it,
## the flames lean and the fire burns faster. Walls raised on the windward side of the fire (two pads on the ground
## show where) shelter it, each taking a share of the wind. Lightning lights the whole island for a moment and gives
## every creature away. When a storm comes, and how hard it is, is the night's tuning.

signal warned
signal broke
signal passed
signal struck

enum Phase { CALM, RISING, BLOWING, FADING }

const PADS := 2
const PAD_DISTANCE := 4.0
const PAD_ANGLE := 0.36

var night: Night
var phase: int = Phase.CALM
## How hard it blows, 0 to 1.
var intensity := 0.0
## Where the wind blows to, on the ground (x, z), length 1.
var wind := Vector2.RIGHT
## Walls standing where they shelter the fire, up to PADS, and the share of the wind they take off it.
var shelter_walls := 0
var shelter := 0.0
## 1 as lightning strikes, fading to 0: how clearly the creatures show.
var reveal := 0.0
## Seconds until the storm breaks (RISING) or passes (BLOWING).
var phase_time := 0.0

var _next := 0
var _length := 0.0
var _bolt_in := 0.0
var _thunder_in := -1.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()

@onready var _rain: GPUParticles3D = $Rain
@onready var _pads: Array[MeshInstance3D] = [$PadA, $PadB]
@onready var _wind_sound: AudioStreamPlayer = $Wind
@onready var _rain_sound: AudioStreamPlayer = $RainSound
@onready var _thunder: AudioStreamPlayer = $Thunder


func setup(n: Night) -> void:
	night = n
	_rng.seed = 500 + n.scenario * 31
	_rain.emitting = false
	for p in _pads:
		p.hide()
	_wind_sound.finished.connect(func() -> void:
		if intensity > 0.0:
			_wind_sound.play())
	_apply()


## The storm starts to rise now and breaks after the warning.
func rise(length: float) -> void:
	phase = Phase.RISING
	phase_time = night.tuning.storm_warning
	_length = length
	wind = Vector2.from_angle(_rng.randf() * TAU)
	_wind_sound.play()
	var f := night.fire.global_position
	for k in PADS:
		var side := (-wind).rotated(PAD_ANGLE * (1.0 if k == 0 else -1.0))
		var at := Vector2(f.x, f.z) + side * PAD_DISTANCE
		_pads[k].global_position = night.island.ground_at(at.x, at.y) + Vector3.UP * 0.07
		_pads[k].rotation.y = atan2(side.x, side.y)
	warned.emit()


func is_near() -> bool:
	return phase == Phase.RISING or phase == Phase.BLOWING


func _process(delta: float) -> void:
	if night == null:
		return
	_t += delta
	var storms := night.tuning.storms
	if phase == Phase.CALM and not night.ended and _next < storms.size() and night.elapsed >= storms[_next].x - night.tuning.storm_warning:
		rise(storms[_next].y)
		_next += 1
	phase_time -= delta
	if night.ended and is_near():
		phase = Phase.FADING
	match phase:
		Phase.RISING:
			intensity = move_toward(intensity, 0.3, delta * 0.06)
			if phase_time <= 0.0:
				phase = Phase.BLOWING
				phase_time = _length
				_bolt_in = 1.2
				broke.emit()
		Phase.BLOWING:
			intensity = move_toward(intensity, 1.0, delta * 0.7)
			_bolt_in -= delta
			if _bolt_in <= 0.0:
				_strike()
			if phase_time <= 0.0:
				phase = Phase.FADING
				passed.emit()
		Phase.FADING:
			intensity = move_toward(intensity, 0.0, delta * 0.35)
			if intensity <= 0.0:
				phase = Phase.CALM
				_wind_sound.stop()
	reveal = move_toward(reveal, 0.0, delta / 1.8)
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			_thunder.pitch_scale = _rng.randf_range(0.88, 1.08)
			_thunder.play()
	_count_shelter(delta)
	_apply()


func _strike() -> void:
	reveal = 1.0
	_thunder_in = _rng.randf_range(0.25, 0.7)
	_bolt_in = night.tuning.lightning_every * _rng.randf_range(0.8, 1.25)
	struck.emit()


## A wall shelters the fire when it stands near it on the side the wind comes from; two on one spot count once.
func _count_shelter(delta: float) -> void:
	var held: Array[float] = []
	if is_near():
		var f := night.fire.global_position
		for node in get_tree().get_nodes_in_group("walls"):
			var w := (node as Node3D).global_position
			var off := Vector2(w.x - f.x, w.z - f.z)
			if off.length() > night.tuning.shelter_range:
				continue
			var a := (-wind).angle_to(off)
			if absf(a) > 0.95:
				continue
			var apart := true
			for b in held:
				if absf(a - b) < 0.25:
					apart = false
			if apart:
				held.append(a)
	shelter_walls = mini(held.size(), PADS)
	shelter = move_toward(shelter, float(shelter_walls) / PADS, delta * 1.5)


func _apply() -> void:
	var fire := night.fire
	fire.weather_burn = lerpf(1.0, night.tuning.storm_burn, intensity * (1.0 - shelter)) if phase != Phase.RISING else 1.0
	var gust := 0.85 + 0.15 * sin(_t * 5.0) * sin(_t * 1.7)
	fire.wind = wind * intensity * gust * (1.0 - 0.75 * shelter)
	RenderingServer.global_shader_parameter_set("storm", intensity)
	# The flash holds for a moment, then falls away in one step after another (never a strobe).
	RenderingServer.global_shader_parameter_set("storm_flash", ceilf(clampf((reveal - 0.35) / 0.6, 0.0, 1.0) * 4.0) / 4.0)
	RenderingServer.global_shader_parameter_set("fog_far", lerpf(150.0, 105.0, intensity))
	# The rain falls round the keeper, driven by the wind.
	var k := night.keeper.global_position
	_rain.emitting = intensity > 0.32
	_rain.amount_ratio = clampf(intensity, 0.05, 1.0)
	_rain.global_position = k + Vector3(-wind.x * 4.0, 9.0, -wind.y * 4.0)
	(_rain.process_material as ParticleProcessMaterial).direction = Vector3(wind.x * 0.5, -1.0, wind.y * 0.5)
	_wind_sound.volume_db = lerpf(-24.0, -1.0, sqrt(intensity))
	# Heard as long as it falls.
	if _rain.emitting != _rain_sound.playing:
		_rain_sound.playing = _rain.emitting
	_rain_sound.volume_db = linear_to_db(clampf((intensity - 0.3) / 0.5, 0.01, 1.0)) - 4.0
	for n in PADS:
		_pads[n].visible = is_near() and not _covered(_pads[n].global_position)
		_pads[n].scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 5.0))


func _covered(at: Vector3) -> bool:
	if shelter_walls >= PADS:
		return true
	for node in get_tree().get_nodes_in_group("walls"):
		if (node as Node3D).global_position.distance_to(at) < 1.6:
			return true
	return false
