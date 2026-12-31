class_name Shade
extends CharacterBody3D
## A shadow creature. It never steps into a light: it prowls around the edge of the fire's light, hunts the keeper
## when she is out in the dark and close enough to notice, and hits her on contact. As the fire shrinks it grows
## bolder: it notices her from further away and moves faster. A scare from the brand sends it reeling back.

enum Mode { PROWL, HUNT, RECOIL, FADE, SNUFF, BREAK }

const GRAVITY := 22.0

var night: Night
var tuning: NightTuning
## What the creature is doing (Mode).
var state: int = Mode.PROWL
## Seconds until it can hit again.
var hit_cooldown := 0.0
## 0 at a full fire, 1 when the fire is out.
var boldness := 0.0
var speed_scale := 1.0
var damage_scale := 1.0
## walker, snuffer or brute.
var kind := "walker"

var _prowl_angle := 0.0
var _prowl_dir := 1.0
var _prowl_gap := 3.0
var _recoil_time := 0.0
var _recoil_from := Vector3.ZERO
var _phase := 0.0
var _lunge := 0.0
var _growl_cooldown := 0.0
var _torch: Torch
var _wall: Wall
var _check_time := 0.0
var _check_from := Vector3.ZERO
var _detour := 0.0
var _detour_side := 1.0
var _material: ShaderMaterial

@onready var _figure: Node3D = $Figure
@onready var _arm_l: Node3D = $Figure/ArmL
@onready var _arm_r: Node3D = $Figure/ArmR
@onready var _body: Node3D = $Figure/Body
@onready var _telltale: AudioStreamPlayer3D = $Telltale
@onready var _trail: GPUParticles3D = $Trail
@onready var _dust: GPUParticles3D = $Dust


func _ready() -> void:
	add_to_group("shades")


func setup(n: Night, t: NightTuning, rng: RandomNumberGenerator, k: ShadeKind = null) -> void:
	night = n
	tuning = t
	if k != null:
		kind = k.kind
		speed_scale = k.speed_scale
		damage_scale = k.damage_scale
		_figure.scale = k.body_scale
		var cs := $Shape as CollisionShape3D
		var cap := (cs.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius = 0.4 * k.body_scale.x
		cap.height = maxf(1.6 * k.body_scale.y, cap.radius * 2.0 + 0.1)
		cs.shape = cap
		cs.position.y = cap.height * 0.5
	# Its telltale: the snuffer whistles while it runs at a torch, the brute stamps as it walks.
	var sounds := {"snuffer": "res://assets/audio/fs_45482_Wind.wav", "brute": "res://assets/audio/fs_753178_Monster-Stomp-Footsteps-Sequence.wav"}
	if sounds.has(kind):
		_telltale.stream = load(sounds[kind])
		_telltale.volume_db = 6.0 if kind == "snuffer" else -2.0
		_telltale.pitch_scale = 1.3 if kind == "snuffer" else 0.85
	var extras := {"snuffer": ["Snout", "SpineA", "SpineB"], "brute": ["ShoulderL", "ShoulderR"]}
	for name in extras.get(kind, []):
		(get_node("Figure/Body/" + name) as Node3D).visible = true
	_prowl_angle = atan2(global_position.z, global_position.x)
	_prowl_dir = 1.0 if rng.randf() < 0.5 else -1.0
	_prowl_gap = rng.randf_range(2.5, 5.0)
	_phase = rng.randf() * TAU
	# Each creature fades on its own, so it gets its own copy of the material.
	_material = (load("res://materials/shade.tres") as ShaderMaterial).duplicate()
	var eye := (load("res://materials/eye.tres") as ShaderMaterial).duplicate()
	if k != null:
		_material.set_shader_parameter("body", k.body_color)
		_material.set_shader_parameter("rim", k.rim_color)
		eye.set_shader_parameter("color", k.eye_color)
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.material_override = eye if m.name.begins_with("Eye") else _material


func _physics_process(delta: float) -> void:
	if night == null:
		return
	var fire := night.fire
	boldness = 1.0 - fire.fuel_ratio()
	var notice := tuning.shade_notice + tuning.shade_notice_bold * boldness
	var speed := tuning.shade_speed * (1.0 + tuning.shade_bold_speed * boldness) * speed_scale
	var keeper := night.keeper
	var to_keeper := keeper.global_position - global_position
	to_keeper.y = 0.0
	var keeper_safe := night.is_safe(keeper.global_position)
	hit_cooldown = maxf(hit_cooldown - delta, 0.0)
	_growl_cooldown -= delta
	_lunge = move_toward(_lunge, 0.0, delta * 3.0)

	var target := global_position
	# The snuffer goes for the nearest lit torch whenever one burns.
	if kind == "snuffer" and (state == Mode.PROWL or state == Mode.HUNT):
		var t := _nearest_lit_torch()
		if t != null:
			state = Mode.SNUFF
			_torch = t
	# The brute goes for the nearest wall standing within reach and breaks through it.
	if kind == "brute" and state == Mode.PROWL:
		var w := _nearest_wall(18.0)
		if w != null:
			state = Mode.BREAK
			_wall = w
	match state:
		Mode.BREAK:
			if not is_instance_valid(_wall) or _wall.broken:
				state = Mode.PROWL
			else:
				target = _wall.global_position
		Mode.SNUFF:
			if not is_instance_valid(_torch) or not _torch.lit:
				state = Mode.PROWL
			else:
				target = _torch.global_position
				var gap := Vector2(_torch.global_position.x - global_position.x, _torch.global_position.z - global_position.z).length()
				if gap < 1.2:
					_torch.go_dark()
					_lunge = 1.0
					scare(_torch.global_position)
		Mode.PROWL:
			var c := fire.global_position
			var ring := maxf(fire.light_radius, 1.0) + _prowl_gap
			_prowl_angle += _prowl_dir * delta * speed * 0.6 / maxf(ring, 4.0)
			target = c + Vector3(cos(_prowl_angle), 0.0, sin(_prowl_angle)) * ring
			if not keeper_safe and not keeper.dead and to_keeper.length() < notice:
				state = Mode.HUNT
				# The telltale: a growl when it starts the hunt.
				if _growl_cooldown <= 0.0:
					Sfx.at(Sfx.GROWL, global_position + Vector3.UP)
					_growl_cooldown = 6.0
		Mode.HUNT:
			target = keeper.global_position
			if keeper_safe or keeper.dead or to_keeper.length() > notice * 1.4:
				state = Mode.PROWL
				_prowl_angle = atan2(global_position.z - fire.global_position.z, global_position.x - fire.global_position.x)
		Mode.RECOIL:
			_recoil_time -= delta
			var away := global_position - _recoil_from
			away.y = 0.0
			target = global_position + away.normalized() * 4.0
			speed *= 1.7
			if _recoil_time <= 0.0:
				state = Mode.PROWL
				_prowl_angle = atan2(global_position.z - fire.global_position.z, global_position.x - fire.global_position.x)
		Mode.FADE:
			target = global_position
			speed = 0.0

	var want := target - global_position
	want.y = 0.0
	if want.length() > 0.3:
		want = want.normalized() * speed
	else:
		want = Vector3.ZERO
	want = _steer_round(want, delta)
	want = _keep_out_of_light(want, speed)
	want = _keep_on_land(want, speed)
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-6.0 * delta))
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-6.0 * delta))
	velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	if kind == "brute":
		for i in get_slide_collision_count():
			var w := get_slide_collision(i).get_collider() as Wall
			if w != null and not w.broken:
				w.crumble(global_position)
				night.wall_broken(w, self)
				_lunge = 1.0

	if state == Mode.HUNT and to_keeper.length() < 1.4 and hit_cooldown <= 0.0 and not keeper_safe:
		if keeper.take_damage(tuning.shade_damage * damage_scale, self) > 0.0:
			hit_cooldown = tuning.shade_hit_every
			_lunge = 1.0
	_animate(delta)


## Walked into a rock, a tree or a wall and making no headway: side-step for a moment, then try again.
func _steer_round(want: Vector3, delta: float) -> Vector3:
	_check_time += delta
	if _check_time >= 0.6:
		var moved := Vector2(global_position.x - _check_from.x, global_position.z - _check_from.z).length()
		if want.length() > 1.0 and moved < want.length() * 0.6 * 0.3 and _detour <= 0.0:
			_detour = 1.0
			_detour_side = -_detour_side
		_check_time = 0.0
		_check_from = global_position
	if _detour > 0.0:
		_detour -= delta
		return want.rotated(Vector3.UP, _detour_side * 1.25)
	return want


func _nearest_wall(reach: float) -> Wall:
	var best: Wall = null
	var best_d := reach
	for node in get_tree().get_nodes_in_group("walls"):
		var w := node as Wall
		var d := w.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = w
	return best


func _nearest_lit_torch() -> Torch:
	var best: Torch = null
	var best_d := 40.0
	for node in get_tree().get_nodes_in_group("torches"):
		var t := node as Torch
		if t == null or not t.lit:
			continue
		var d := t.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = t
	return best


## Never steps into a light: a step that would enter one turns along its edge; inside one it flees outward.
## A snuffer fears only the campfire: torch light is what it hunts.
func _keep_out_of_light(want: Vector3, speed: float) -> Vector3:
	var torches := kind != "snuffer"
	var inside := night.light_holding(global_position, 0.2, torches)
	if inside.w > 0.0:
		var out := global_position - Vector3(inside.x, global_position.y, inside.z)
		out.y = 0.0
		if out.length() < 0.01:
			out = Vector3.RIGHT
		return out.normalized() * maxf(speed, 2.0) * 1.8
	# Look a short, fixed way ahead: a fast creature looking further would turn away well short of the light's edge.
	var ahead := global_position + want.limit_length(1.2) * 0.8
	var l := night.light_holding(ahead, 0.6, torches)
	if l.w > 0.0:
		var radial := ahead - Vector3(l.x, ahead.y, l.z)
		radial.y = 0.0
		var n := radial.normalized()
		var tangent := want - n * want.dot(n)
		if want.dot(n) > 0.0:
			tangent = want
		return tangent
	return want


func _keep_on_land(want: Vector3, speed: float) -> Vector3:
	var ahead := global_position + want * 0.6
	if night.island.height_at(ahead.x, ahead.z) < 0.2:
		var home := -global_position
		home.y = 0.0
		return home.normalized() * speed
	return want


func scare(from: Vector3) -> void:
	if state == Mode.FADE:
		return
	state = Mode.RECOIL
	_recoil_time = 2.4
	_recoil_from = from
	_lunge = -1.0


## Dawn: the creature thins out and is gone.
func dissolve() -> void:
	state = Mode.FADE
	remove_from_group("shades")
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _material.set_shader_parameter("fade", v), 1.0, 0.0, 1.8)
	tw.tween_callback(queue_free)


func _animate(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if _telltale.stream != null:
		var on := state == Mode.SNUFF if kind == "snuffer" else (flat.length() > 0.5 and state != Mode.FADE)
		if on and not _telltale.playing:
			_telltale.play()
		elif not on and _telltale.playing:
			_telltale.stop()
		# What the eye catches: pale wisps trail the snuffer on a torch run; dust jumps where the brute stamps.
		_trail.emitting = kind == "snuffer" and on
		_dust.emitting = kind == "brute" and on
	_phase += delta * (3.0 + flat.length() * 2.5)
	if flat.length() > 0.2:
		_figure.rotation.y = lerp_angle(_figure.rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-8.0 * delta))
	var s := sin(_phase)
	_arm_l.rotation.x = 0.4 + s * 0.7 + _lunge * 1.2
	_arm_r.rotation.x = 0.4 - s * 0.7 + _lunge * 1.2
	_body.position.y = 0.95 + absf(cos(_phase)) * 0.12
	_body.rotation.x = -0.35 - _lunge * 0.3
	# Near a light it flickers thin.
	var near_light := night.light_holding(global_position, 1.2).w > 0.0
	if _material != null and state != Mode.FADE:
		_material.set_shader_parameter("fade", 0.55 if near_light and fmod(_phase, 1.0) < 0.5 else 1.0)
