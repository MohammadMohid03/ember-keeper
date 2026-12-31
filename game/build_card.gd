class_name BuildCard
extends PosterPanel
## The BUILD card: TORCH (one log) and WALL (one stone), and at the fire AXE and PICK, crafted from a carried log and
## stones banked on the camp's pile. Each option dims while it can't be paid for (or, for crafting, away from the
## fire). It drops in as a tray above the keeper and closes after a choice, on BUILD again, or on the back button.

signal chose(what: String)

@onready var torch_button: ActionButton = $Box/Here/Options/TorchBox/TorchButton
@onready var wall_button: ActionButton = $Box/Here/Options/WallBox/WallButton
@onready var torch_cost: CostTag = $Box/Here/Options/TorchBox/TorchCost
@onready var wall_cost: CostTag = $Box/Here/Options/WallBox/WallCost
@onready var axe_button: ActionButton = $Box/Fire/Craft/AxeBox/AxeButton
@onready var pick_button: ActionButton = $Box/Fire/Craft/PickBox/PickButton
@onready var axe_cost: CostTag = $Box/Fire/Craft/AxeBox/AxeCost
@onready var pick_cost: CostTag = $Box/Fire/Craft/PickBox/PickCost
@onready var craft_heading: Label = $Box/Fire/CraftHeading
@onready var hearth_button: ActionButton = $Box/Fire/Craft/HearthBox/HearthButton
@onready var hearth_cost: CostTag = $Box/Fire/Craft/HearthBox/HearthCost


func _ready() -> void:
	hide()
	torch_button.activated.connect(func() -> void: chose.emit("torch"))
	wall_button.activated.connect(func() -> void: chose.emit("wall"))
	axe_button.activated.connect(func() -> void: chose.emit("axe"))
	pick_button.activated.connect(func() -> void: chose.emit("pick"))
	hearth_button.activated.connect(func() -> void: chose.emit("hearth"))


func open() -> void:
	show()
	pivot_offset = Vector2(size.x, 0.0)
	scale = Vector2.ONE * 0.85
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 1.0, 0.1)


func close() -> void:
	hide()


func refresh(k: Keeper) -> void:
	torch_button.usable = k.can_build("torch")
	wall_button.usable = k.can_build("wall")
	torch_cost.show_cost(k.tuning.torch_wood, 0)
	wall_cost.show_cost(0, k.tuning.wall_stone)
	axe_button.usable = k.can_craft("axe")
	pick_button.usable = k.can_craft("pick")
	axe_cost.show_cost(k.craft_cost("axe").x, k.craft_cost("axe").y, "OWNED" if k.has_axe else "")
	pick_cost.show_cost(k.craft_cost("pick").x, k.craft_cost("pick").y, "OWNED" if k.has_pick else "")
	hearth_button.usable = k.can_craft("hearth")
	hearth_cost.show_cost(k.craft_cost("hearth").x, k.craft_cost("hearth").y, "BUILT" if k.night.fire.is_hearth else "")
	craft_heading.text = "AT THE FIRE: %d STONE BANKED" % k.night.fire.stones
