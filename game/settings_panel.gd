class_name SettingsPanel
extends PosterPanel
## Settings: how fast a drag turns the camera, and the volume of effects, ambience and menu sounds. Saved at once.

signal closed

@onready var _look: HSlider = $Box/LookRow/LookSlider
@onready var _sfx: HSlider = $Box/SfxRow/SfxSlider
@onready var _amb: HSlider = $Box/AmbRow/AmbSlider
@onready var _ui: HSlider = $Box/UiRow/UiSlider
@onready var _back: Button = $Box/BackButton


func _ready() -> void:
	GameSettings.ensure_loaded()
	_look.value = GameSettings.look_speed
	_sfx.value = GameSettings.volumes["SFX"]
	_amb.value = GameSettings.volumes["Ambience"]
	_ui.value = GameSettings.volumes["UI"]
	_look.value_changed.connect(func(v: float) -> void: GameSettings.look_speed = v; GameSettings.save())
	_sfx.value_changed.connect(func(v: float) -> void: _set_volume("SFX", v))
	_amb.value_changed.connect(func(v: float) -> void: _set_volume("Ambience", v))
	_ui.value_changed.connect(func(v: float) -> void: _set_volume("UI", v))
	_back.pressed.connect(close)


func _set_volume(bus: String, v: float) -> void:
	GameSettings.volumes[bus] = v
	GameSettings.apply_audio()
	GameSettings.save()


func close() -> void:
	Sfx.ui(Sfx.BACK)
	hide()
	closed.emit()
