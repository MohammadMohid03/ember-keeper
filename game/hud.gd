class_name Hud
extends CanvasLayer
## The play HUD: the fire's fuel, the keeper's health and brand, the clock to dawn, what she carries, and the touch
## controls (stick, look pad, GATHER, FEED FIRE, LIGHT BRAND / SCARE, PAUSE). Every control sits inside the screen's
## safe area with a margin of its own.

signal pause_requested

const MARGIN := 40.0

@export var night_path: NodePath

var night: Night
var _flash := 0.0
var _goal_time := 6.0

@onready var safe: Control = $Safe
@onready var stick: MoveStick = $Safe/MoveStick
@onready var look_pad: LookPad = $Safe/LookPad
@onready var vitals: Vitals = $Safe/Vitals
@onready var clock: NightClock = $Safe/NightClock
@onready var storm_view: StormView = $Safe/StormView
@onready var goal_label: Label = $Safe/GoalLabel
@onready var gather_button: ActionButton = $Safe/GatherButton
@onready var feed_button: ActionButton = $Safe/FeedButton
@onready var brand_button: ActionButton = $Safe/BrandButton
@onready var pause_button: ActionButton = $Safe/PauseButton
@onready var build_button: ActionButton = $Safe/BuildButton
@onready var build_card: BuildCard = $Safe/BuildCard
@onready var carry_slots: CarrySlots = $Safe/CarrySlots
@onready var vignette: ColorRect = $Vignette
@onready var story_line: Label = $Safe/StoryLine

var _story_time := 0.0


## One short line of the story, shown for a few seconds and faded out.
func say(line: String, seconds := 6.0) -> void:
	story_line.text = line
	_story_time = seconds
	story_line.modulate.a = 0.0
	create_tween().tween_property(story_line, "modulate:a", 1.0, 0.6)


func _ready() -> void:
	night = get_node(night_path) as Night
	if not night.is_node_ready():
		await night.ready
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	look_pad.dragged.connect(func(d: Vector2) -> void: night.camera_rig.add_look(d))
	gather_button.activated.connect(_on_gather)
	feed_button.activated.connect(_on_feed)
	brand_button.activated.connect(_on_brand)
	pause_button.activated.connect(func() -> void: pause_requested.emit())
	build_button.activated.connect(_toggle_card)
	build_card.chose.connect(_on_build)
	var k := night.keeper
	k.hurt.connect(_on_hurt)
	night.fire.fed.connect(func(_added: float) -> void: vitals.flare())
	clock.night_seconds = night.tuning.night_seconds
	k.carried_changed.connect(func() -> void: carry_slots.items = k.carried)
	carry_slots.slots = night.tuning.carry_max
	carry_slots.items = k.carried
	var st := night.storm
	storm_view.storm = st
	st.warned.connect(func() -> void: say("WIND FROM THE SEA. WALL UP THE FIRE!", 6.0))
	st.passed.connect(func() -> void: say("THE STORM HAS PASSED.", 4.0))
	if night.tuning.start_line != "":
		say(night.tuning.start_line, 7.0)
	night.finished.connect(func(result: String, _why: String) -> void:
		if result == "win" and night.tuning.dawn_line != "":
			say(night.tuning.dawn_line, 8.0))


## Keep every control inside the display's safe area (the camera cut-out, rounded corners, the gesture bar).
func _apply_safe_area() -> void:
	var vp := get_viewport().get_visible_rect().size
	var screen := Vector2(DisplayServer.screen_get_size())
	var area := Rect2(DisplayServer.get_display_safe_area())
	var inset := Rect2(Vector2.ZERO, vp)
	if screen.x > 0.0 and screen.y > 0.0 and area.size.x > 0.0 and OS.has_feature("mobile"):
		var s := vp / screen
		inset = Rect2(area.position * s, area.size * s)
	safe.offset_left = inset.position.x + MARGIN
	safe.offset_top = inset.position.y + MARGIN * 0.6
	safe.offset_right = -(vp.x - inset.end.x) - MARGIN
	safe.offset_bottom = -(vp.y - inset.end.y) - MARGIN * 0.6


func _process(delta: float) -> void:
	var k := night.keeper
	var f := night.fire
	k.move_input = stick.vector if not night.ended else Vector2.ZERO
	vitals.fuel = f.fuel
	vitals.fuel_ratio = f.fuel_ratio()
	vitals.fire_lit = f.lit
	vitals.hearth = f.is_hearth
	vitals.health_ratio = clampf(k.health / k.max_health, 0.0, 1.0)
	vitals.brand_ratio = k.brand_time / night.tuning.brand_seconds if k.has_brand else 0.0
	clock.time_left = night.time_left
	_goal_time -= delta
	goal_label.modulate.a = clampf(_goal_time, 0.0, 1.0)
	if _story_time > 0.0:
		_story_time -= delta
		if _story_time <= 1.0:
			story_line.modulate.a = clampf(_story_time, 0.0, 1.0)
	gather_button.usable = k.can_gather()
	feed_button.usable = k.can_feed()
	if k.has_brand:
		brand_button.text = "SCARE"
		brand_button.glyph = &"scare"
		brand_button.usable = k.can_scare()
	else:
		brand_button.text = "LIGHT BRAND"
		brand_button.glyph = &"brand"
		brand_button.usable = k.can_light_brand()
	build_button.usable = not k.dead and not night.ended
	if build_card.visible:
		build_card.refresh(k)
		if night.ended:
			build_card.close()
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	(vignette.material as ShaderMaterial).set_shader_parameter("strength", _flash)


func _on_gather() -> void:
	var k := night.keeper
	var p := k.nearest_pickup()
	if p != null:
		var kind := p.kind
		if k.gather():
			Sfx.at(Sfx.GATHER_WOOD if kind == "wood" else Sfx.GATHER_STONE, k.global_position)
	elif k.nearest_pile() != null:
		var w := k.nearest_pile()
		if k.gather():
			Sfx.at(Sfx.CHOP if w.kind == "wood" else Sfx.STRIKE, w.global_position + Vector3.UP * 0.5)


func _on_feed() -> void:
	var k := night.keeper
	if k.feed():
		Sfx.at(Sfx.FEED, night.fire.global_position)


func _on_brand() -> void:
	var k := night.keeper
	if k.has_brand:
		if k.scare():
			Sfx.at(Sfx.SCARE, k.global_position)
	elif k.light_brand():
		Sfx.at(Sfx.BRAND, k.global_position)


func _toggle_card() -> void:
	if build_card.visible:
		build_card.close()
	else:
		build_card.refresh(night.keeper)
		build_card.open()


## The back button closes the card first; true when it did.
func close_card() -> bool:
	if build_card.visible:
		build_card.close()
		return true
	return false


func _on_build(what: String) -> void:
	var k := night.keeper
	if what == "torch" or what == "wall":
		if k.build(what):
			Sfx.at(Sfx.BUILD_TORCH if what == "torch" else Sfx.BUILD_WALL, k.build_spot())
			build_card.close()
	elif k.craft(what):
		Sfx.at(Sfx.CRAFT, k.global_position)
		build_card.close()


func _on_hurt(_amount: float) -> void:
	_flash = 1.0
	vitals.hit()
	Sfx.at(Sfx.HURT, night.keeper.global_position)
