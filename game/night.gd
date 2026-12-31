class_name Night
extends Node3D
## One night on the island, sets up the scenario's start state from its tuning, runs the clock
## to dawn, washes driftwood up on the beaches, and decides the result: a win when the fire is still burning at dawn,
## a loss when the fire goes out or the keeper's health reaches 0.

signal finished(result: String, why: String)

const LOG_SCENE := preload("res://scenes/Log.tscn")
const STONE_SCENE := preload("res://scenes/Stone.tscn")
const SHADE_SCENE := preload("res://scenes/Shade.tscn")
const TORCH_SCENE := preload("res://scenes/Torch.tscn")
const WALL_SCENE := preload("res://scenes/Wall.tscn")
const TREE_SCENE := preload("res://scenes/FallenTree.tscn")
const BOULDER_SCENE := preload("res://scenes/Boulder.tscn")
const MOORING_SCENE := preload("res://scenes/Mooring.tscn")

## Tuning per scenario: index n - 1 is scenario n.
@export var tunings: Array[NightTuning] = []

var tuning: NightTuning
var scenario := 1
var time_left := 240.0
var ended := false
var result := ""
var why := ""
var elapsed := 0.0

var _drift_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _slots_taken := {}
## `-- -perf` prints the frame's triangles, draw calls and texture memory every 2 s (budget checks).
var _perf := OS.get_cmdline_user_args().has("-perf")
var _perf_timer := 0.0

@onready var island: Island = $Island
@onready var fire: Campfire = $Campfire
@onready var keeper: Keeper = $Keeper
@onready var camera_rig: FollowCamera = $CameraRig
@onready var pieces: Node3D = $Pieces
@onready var shades: Node3D = $Shades
@onready var builds: Node3D = $Builds
@onready var storm: Storm = $Storm


func _ready() -> void:
	get_tree().paused = false
	scenario = clampi(Scenarios.current, 1, maxi(tunings.size(), 1))
	tuning = tunings[scenario - 1]
	_rng.seed = 1000 + scenario * 17
	_reset_lights()
	time_left = tuning.night_seconds
	var g := island.height_at(0.0, 0.0)
	fire.global_position = Vector3(0.0, g, 0.0)
	fire.setup(tuning, tuning.fire_start_fuel)
	fire.went_out.connect(_on_fire_out)
	# Beside the fire, not in front of it, so the camera sees both.
	keeper.global_position = island.ground_at(2.2, 2.4) + Vector3.UP * 0.2
	keeper.setup(self, tuning)
	keeper.died.connect(_on_keeper_died)
	camera_rig.yaw = 0.0
	_place_start_pieces()
	_place_work_piles()
	_place_mooring()
	for st in tuning.start_torches:
		plant_torch(Vector3(st.x, 0.0, st.y), st.z)
	for sw in tuning.start_walls:
		raise_wall(Vector3(sw.x, 0.0, sw.y), sw.z)
	_spawn_shades()
	_drift_timer = tuning.driftwood_every * 0.5
	storm.setup(self)
	_show_from_arguments()


## `-- -scenario <n> -show build|storm|shelter|pause|win|lose` goes to that moment of the night at once (a win is saved as any other).
func _show_from_arguments() -> void:
	var args := OS.get_cmdline_user_args()
	var k := args.find("-show")
	if k == -1 or k + 1 >= args.size():
		return
	await get_tree().create_timer(0.5).timeout
	match args[k + 1]:
		"build":
			keeper.carried.assign(["wood", "stone"])
			keeper.carried_changed.emit()
			for n in 3:
				fire.add_stone()
			($Hud as Hud)._toggle_card()
		"storm", "shelter":
			storm.rise(60.0)
			storm.phase_time = 1.0
			if args[k + 1] == "shelter":
				for p: MeshInstance3D in storm._pads:
					raise_wall(p.global_position, p.rotation.y)
		"pause":
			($PauseMenu as PauseMenu).open()
		"win":
			time_left = 0.1
		"lose":
			fire.fuel = 0.1


func _reset_lights() -> void:
	for k in 8:
		RenderingServer.global_shader_parameter_set("light_%d" % k, Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("dawn", 0.0)
	RenderingServer.global_shader_parameter_set("storm", 0.0)
	RenderingServer.global_shader_parameter_set("storm_flash", 0.0)
	RenderingServer.global_shader_parameter_set("fog_far", 150.0)


func _place_start_pieces() -> void:
	var logs := tuning.start_logs
	var stones := tuning.start_stones
	var placed := 0
	var tries := 0
	while placed < logs + stones and tries < 400:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(7.0, 19.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if not island.is_land(x, z) or not island.is_clear(x, z, 1.2):
			continue
		var scene := LOG_SCENE if placed < logs else STONE_SCENE
		var p := scene.instantiate() as Pickup
		pieces.add_child(p)
		p.global_position = island.ground_at(x, z)
		placed += 1


## Where her boat was tied: a broken mooring post on the beach facing the lighthouse, a painted plank of her boat
## washed up beside it.
func _place_mooring() -> void:
	var lh := ($Lighthouse as Node3D).global_position
	var dir := Vector3(lh.x, 0.0, lh.z).normalized()
	var r := Island.COAST + 4.0
	while r > 20.0 and island.height_at(dir.x * r, dir.z * r) < 0.4:
		r -= 0.5
	var m := MOORING_SCENE.instantiate() as Node3D
	builds.add_child(m)
	m.global_position = island.ground_at(dir.x * r, dir.z * r)
	m.rotation.y = atan2(dir.x, dir.z)


## Fallen trees in the woods and boulders on the hills, each worked by GATHER taps.
func _place_work_piles() -> void:
	var wanted := {"wood": tuning.fallen_trees, "stone": tuning.boulders}
	for kind: String in wanted:
		var placed := 0
		var tries := 0
		while placed < int(wanted[kind]) and tries < 300:
			tries += 1
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(14.0, 34.0)
			var x := cos(a) * r
			var z := sin(a) * r
			if island.height_at(x, z) < 1.2 or not island.is_clear(x, z, 2.2):
				continue
			var w := (TREE_SCENE if kind == "wood" else BOULDER_SCENE).instantiate() as WorkPile
			builds.add_child(w)
			w.global_position = island.ground_at(x, z) - Vector3.UP * 0.1
			w.rotation.y = _rng.randf() * TAU
			island.obstacles.append(Vector4(x, 0.0, z, 2.0 if kind == "wood" else 1.0))
			placed += 1


## A piece worked off a fallen tree or a boulder drops beside it, toward the keeper.
func drop_piece(kind: String, from: Vector3, toward: Vector3) -> Pickup:
	var side := toward - from
	side.y = 0.0
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var at := from + side * 1.3
	var p := (LOG_SCENE if kind == "wood" else STONE_SCENE).instantiate() as Pickup
	pieces.add_child(p)
	p.global_position = island.ground_at(at.x, at.z)
	p.scale = Vector3.ONE * 0.3
	create_tween().tween_property(p, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


func _spawn_shades() -> void:
	for k in tuning.shade_count:
		var a := k * TAU / tuning.shade_count + _rng.randf_range(-0.4, 0.4)
		var r := _rng.randf_range(20.0, 30.0)
		var x := cos(a) * r
		var z := sin(a) * r
		var s := SHADE_SCENE.instantiate() as Shade
		shades.add_child(s)
		s.global_position = island.ground_at(x, z) + Vector3.UP * 0.3
		var kind := tuning.shade_kinds[k] as ShadeKind if k < tuning.shade_kinds.size() else null
		s.setup(self, tuning, _rng, kind)


func _process(delta: float) -> void:
	if ended:
		return
	time_left -= delta
	elapsed += delta
	# The sky starts to warm in the last 30 seconds.
	var pre := clampf((30.0 - time_left) / 30.0, 0.0, 1.0) * 0.45
	RenderingServer.global_shader_parameter_set("dawn", pre)
	if time_left <= 0.0:
		time_left = 0.0
		_finish("win", "dawn")
		return
	# He watches her fire: when it runs low, he signals twice as often.
	($Lighthouse as Lighthouse).signal_every = 12.0 if fire.fuel_ratio() < 0.25 else 24.0
	_drift_timer -= delta
	if _drift_timer <= 0.0:
		_drift_timer = tuning.driftwood_every
		_wash_up_driftwood()
	if _perf:
		_perf_timer -= delta
		if _perf_timer <= 0.0:
			_perf_timer = 2.0
			print("perf: triangles %d, draw calls %d, textures %.1f MB" % [
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])


func _wash_up_driftwood() -> void:
	var loose := 0
	for p in get_tree().get_nodes_in_group("pickups"):
		if (p as Pickup).kind == "wood" and (p as Node3D).global_position.length() > 30.0:
			loose += 1
	if loose >= tuning.driftwood_max or island.beach_spots.is_empty():
		return
	var spot: Vector3 = island.beach_spots[_rng.randi_range(0, island.beach_spots.size() - 1)]
	var p := LOG_SCENE.instantiate() as Pickup
	pieces.add_child(p)
	p.global_position = spot
	var out := Vector3(spot.x, 0.0, spot.z).normalized() * 6.0
	p.wash_in(Vector3(spot.x + out.x, -0.2, spot.z + out.z))
	Sfx.at(Sfx.WASH, spot)


## True when the point is inside a light the creatures will not enter.
func is_safe(p: Vector3, margin := 0.0) -> bool:
	return light_holding(p, margin).w > 0.0


## The light (xyz centre, w radius) that holds the point, or w = 0 when none does: the campfire, then the torches.
func light_holding(p: Vector3, margin := 0.0, torches := true) -> Vector4:
	if fire.is_lit_at(p, margin):
		var c := fire.global_position
		return Vector4(c.x, c.y, c.z, fire.light_radius)
	if not torches:
		return Vector4.ZERO
	for node in get_tree().get_nodes_in_group("torches"):
		var t := node as Torch
		if t != null and t.is_lit_at(p, margin):
			var g := t.global_position
			return Vector4(g.x, g.y, g.z, t.light_radius)
	return Vector4.ZERO


## Light slots 2..7 of the flat shader are for torches (0 is the campfire, 1 the brand). -1 when all are taken.
func claim_light_slot() -> int:
	for k in range(2, 8):
		if not _slots_taken.has(k):
			_slots_taken[k] = true
			return k
	return -1


func release_light_slot(k: int) -> void:
	_slots_taken.erase(k)
	RenderingServer.global_shader_parameter_set("light_%d" % k, Vector4.ZERO)


## Raises a wall segment at a spot, across the way the keeper faces. Null on a spot a rock or tree already holds.
func raise_wall(at: Vector3, yaw: float) -> Node3D:
	if not island.is_clear(at.x, at.z, 0.4):
		return null
	var w := WALL_SCENE.instantiate() as Wall
	builds.add_child(w)
	w.global_position = island.ground_at(at.x, at.z) - Vector3.UP * 0.1
	w.rotation.y = yaw
	w.raise()
	return w


## Plants a torch at a spot on the ground. Returns null when every light slot is taken.
func plant_torch(at: Vector3, start_fuel := -1.0) -> Torch:
	if _slots_taken.size() >= 6:
		return null
	var t := TORCH_SCENE.instantiate() as Torch
	builds.add_child(t)
	t.global_position = island.ground_at(at.x, at.z)
	t.setup(self, tuning, start_fuel)
	t.went_dark.connect(func(_t: Torch) -> void: Sfx.at(Sfx.LOSE, t.global_position + Vector3.UP * 2.0))
	return t


func wall_broken(w: Wall, _by: Shade) -> void:
	Sfx.at(Sfx.CRUMBLE, w.global_position + Vector3.UP * 0.6)


func _on_fire_out() -> void:
	_finish("lose", "fire")


func _on_keeper_died() -> void:
	_finish("lose", "health")


func _finish(res: String, reason: String) -> void:
	if ended:
		return
	ended = true
	result = res
	why = reason
	if res == "win":
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: RenderingServer.global_shader_parameter_set("dawn", v), 0.45, 1.0, 4.0)
		for s in get_tree().get_nodes_in_group("shades"):
			(s as Shade).dissolve()
		# After the last night the lighthouse keeper's boat sails in to the shore below the camp.
		if tuning.last_night:
			var lh := ($Lighthouse as Node3D).global_position
			var dir := Vector3(lh.x, 0.0, lh.z).normalized()
			var shore := dir * (Island.COAST + 3.0)
			($Boat as Boat).sail(Vector3(lh.x, 0.0, lh.z) - dir * 18.0, Vector3(shore.x, 0.0, shore.z), 9.0)
	finished.emit(res, reason)
