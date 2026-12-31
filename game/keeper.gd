class_name Keeper
extends CharacterBody3D
## The ferry keeper, the player. Walks where the stick points (relative to the camera), carries up to three pieces in
## a visible stack (each one slows her), feeds the fire, lights a brand at it and scares creatures with it. Health
## drops from creature hits and heals slowly inside the fire's light.

signal hurt(amount: float)
signal carried_changed
signal brand_changed
signal gathered(kind: String)
signal fed_fire(pieces: int)
signal scared(count: int)
signal built_something(what: String)
signal worked_pile(pile: WorkPile, done: bool)
signal crafted(what: String)
signal died

const BRAND_SLOT := 1
const GRAVITY := 22.0

var tuning: NightTuning
var night: Night

var max_health := 100.0
var health := 100.0
var dead := false
## Hit pause after a creature's hit, so two hits never land in one moment.
var invulnerable_time := 0.0
var carried: Array[String] = []
var has_brand := false
var brand_time := 0.0
## Tools crafted at the fire: the axe chops fallen trees faster, the pick breaks boulders faster.
var has_axe := false
var has_pick := false
## Set by the touch stick every frame: x right, y down, length up to 1.
var move_input := Vector2.ZERO
## Set by the camera rig: the yaw the stick's "up" points along.
var camera_yaw := 0.0

var _last_safe := Vector3.ZERO
var _marked: Pickup

@onready var figure: KeeperFigure = $Figure


func _ready() -> void:
	add_to_group("player")
	figure.stepped.connect(func() -> void: Sfx.at(Sfx.STEP, global_position))


func setup(n: Night, t: NightTuning) -> void:
	night = n
	tuning = t
	max_health = t.max_health
	health = max_health
	_last_safe = global_position


func _physics_process(delta: float) -> void:
	if tuning == null:
		return
	var input := move_input if not dead and not night.ended else Vector2.ZERO
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_yaw)
	var speed := tuning.walk_speed * (1.0 - tuning.carry_slow * carried.size())
	var want := dir * speed
	var accel := 14.0 if want.length() > 0.1 else 18.0
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-accel * delta))
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-accel * delta))
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	# Keep out of the sea: step back to the last dry spot.
	var island := night.island
	if island.height_at(global_position.x, global_position.z) < -0.3:
		global_position = Vector3(_last_safe.x, global_position.y, _last_safe.z)
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_last_safe = global_position
	var flat := Vector2(velocity.x, velocity.z)
	if dir.length() > 0.15:
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-10.0 * delta))
	figure.animate(delta, flat.length(), carried, has_brand)
	_tick(delta)


func _tick(delta: float) -> void:
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	if has_brand:
		brand_time -= delta
		if brand_time <= 0.0:
			has_brand = false
			brand_changed.emit()
	var p := global_position
	var r := tuning.brand_radius if has_brand else 0.0
	RenderingServer.global_shader_parameter_set("light_%d" % BRAND_SLOT, Vector4(p.x, p.y + 1.6, p.z, r))
	if not dead and night.fire.is_lit_at(p):
		health = minf(max_health, health + tuning.heal_rate * delta)
	# Mark the piece GATHER would take now (none while the arms are full).
	var next: Pickup = nearest_pickup() if not dead and carried.size() < tuning.carry_max else null
	if next != _marked:
		if is_instance_valid(_marked):
			_marked.set_marked(false)
		_marked = next
		if _marked != null:
			_marked.set_marked(true)


func near_fire() -> bool:
	var f := night.fire.global_position
	return Vector2(global_position.x - f.x, global_position.z - f.z).length() < tuning.feed_range


func nearest_pickup() -> Pickup:
	var best: Pickup = null
	var best_d := tuning.gather_range
	for node in get_tree().get_nodes_in_group("pickups"):
		var p := node as Pickup
		if p == null or p.taken:
			continue
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d < best_d:
			best_d = d
			best = p
	return best


## The fallen tree or boulder within reach, when no loose piece is (loose pieces come first).
func nearest_pile() -> WorkPile:
	var best: WorkPile = null
	var best_d := tuning.gather_range + 1.2
	for node in get_tree().get_nodes_in_group("work_piles"):
		var w := node as WorkPile
		if w == null:
			continue
		var d := Vector2(w.global_position.x - global_position.x, w.global_position.z - global_position.z).length()
		if d < best_d:
			best_d = d
			best = w
	return best


func has_tool_for(pile: WorkPile) -> bool:
	return has_axe if pile.kind == "wood" else has_pick


func can_gather() -> bool:
	if dead or carried.size() >= tuning.carry_max:
		return false
	return nearest_pickup() != null or nearest_pile() != null


func can_feed() -> bool:
	return not dead and not carried.is_empty() and near_fire() and night.fire.lit


func can_light_brand() -> bool:
	return not dead and not has_brand and near_fire() and night.fire.lit and night.fire.fuel > tuning.brand_fuel_cost + 1.0


func can_scare() -> bool:
	return not dead and has_brand


func gather() -> bool:
	if not can_gather():
		return false
	var p := nearest_pickup()
	if p == null:
		# Work at a fallen tree or a boulder: a piece drops beside it when the work is done.
		var w := nearest_pile()
		figure.swing()
		var done := w.work(has_tool_for(w), tuning)
		worked_pile.emit(w, done)
		if done:
			night.drop_piece(w.kind, w.global_position, global_position)
		return true
	carried.append(p.kind)
	p.collect()
	gathered.emit(p.kind)
	carried_changed.emit()
	return true


func feed() -> bool:
	if not can_feed():
		return false
	var n := carried.size()
	for kind in carried:
		if kind == "wood":
			night.fire.feed(tuning.log_fuel)
		else:
			night.fire.add_stone()
	carried.clear()
	fed_fire.emit(n)
	carried_changed.emit()
	return true


func light_brand() -> bool:
	if not can_light_brand():
		return false
	if not night.fire.take(tuning.brand_fuel_cost):
		return false
	has_brand = true
	brand_time = tuning.brand_seconds
	brand_changed.emit()
	return true


func scare() -> bool:
	if not can_scare():
		return false
	var count := 0
	for node in get_tree().get_nodes_in_group("shades"):
		var s := node as Shade
		if s != null and s.global_position.distance_to(global_position) < tuning.scare_radius:
			s.scare(global_position)
			count += 1
	brand_time -= tuning.scare_cost
	if brand_time <= 0.0:
		has_brand = false
	brand_changed.emit()
	scared.emit(count)
	return true


func _count(kind: String) -> int:
	return carried.count(kind)


## Where a build goes: a little in front of the keeper.
func build_spot() -> Vector3:
	var fwd := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, figure.rotation.y)
	return global_position + fwd * 1.3


## A torch costs wood, a wall stone, from the keeper's arms; nothing is built in the campfire's ring of stones.
func can_build(what: String) -> bool:
	if dead or night.ended:
		return false
	var spot := build_spot()
	var f := night.fire.global_position
	if Vector2(spot.x - f.x, spot.z - f.z).length() < 2.0:
		return false
	if not night.island.is_land(spot.x, spot.z):
		return false
	if what == "torch":
		return _count("wood") >= tuning.torch_wood
	return _count("stone") >= tuning.wall_stone


func build(what: String) -> bool:
	if not can_build(what):
		return false
	var kind := "wood" if what == "torch" else "stone"
	var cost := tuning.torch_wood if what == "torch" else tuning.wall_stone
	var built: Node3D = null
	if what == "torch":
		built = night.plant_torch(build_spot())
	else:
		built = night.raise_wall(build_spot(), figure.rotation.y)
	if built == null:
		return false
	for k in cost:
		carried.remove_at(carried.rfind(kind))
	built_something.emit(what)
	carried_changed.emit()
	return true


## Crafting at the fire: a carried log plus stones banked on the camp's pile.
func craft_cost(what: String) -> Vector2i:
	match what:
		"axe":
			return Vector2i(tuning.axe_wood, tuning.axe_stones)
		"pick":
			return Vector2i(tuning.pick_wood, tuning.pick_stones)
	return Vector2i(0, tuning.hearth_stones)


func can_craft(what: String) -> bool:
	if dead or night.ended or not near_fire() or not night.fire.lit:
		return false
	if what == "axe" and has_axe or what == "pick" and has_pick:
		return false
	if what == "hearth" and night.fire.is_hearth:
		return false
	var c := craft_cost(what)
	return _count("wood") >= c.x and night.fire.stones >= c.y


func craft(what: String) -> bool:
	if not can_craft(what):
		return false
	var c := craft_cost(what)
	for k in c.x:
		carried.remove_at(carried.rfind("wood"))
	night.fire.spend_stones(c.y)
	match what:
		"axe":
			has_axe = true
		"pick":
			has_pick = true
		"hearth":
			night.fire.make_hearth(tuning.hearth_burn)
	figure.show_tools(has_axe, has_pick)
	crafted.emit(what)
	carried_changed.emit()
	return true


## The one way the keeper is hurt. Returns the damage applied (0 during the short hit pause, or once dead).
func take_damage(amount: float, source: Node) -> float:
	if dead or invulnerable_time > 0.0 or amount <= 0.0:
		return 0.0
	var applied := minf(amount, health)
	health -= applied
	invulnerable_time = 0.5
	figure.stagger()
	if source is Node3D:
		var away := global_position - (source as Node3D).global_position
		away.y = 0.0
		if away.length() > 0.01:
			velocity += away.normalized() * 5.0
	hurt.emit(applied)
	if health <= 0.0:
		dead = true
		died.emit()
	return applied
