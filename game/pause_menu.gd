class_name PauseMenu
extends CanvasLayer
## The pause menu, opened by the PAUSE button or Android's back button. Back closes what is open one step at a time:
## the confirm, then settings, then the menu itself. Leaving the night asks first. The game also pauses here when the
## phone puts it in the background.

@export var night_path: NodePath
@export var hud_path: NodePath
@export var result_path: NodePath

var night: Night

@onready var _menu: Control = $Menu
@onready var _settings: SettingsPanel = $SettingsPanel
@onready var _confirm: Control = $Confirm


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	night = get_node(night_path) as Night
	(get_node(hud_path) as Hud).pause_requested.connect(open)
	$Menu/Box/ResumeButton.pressed.connect(close)
	$Menu/Box/SettingsButton.pressed.connect(_open_settings)
	$Menu/Box/LeaveButton.pressed.connect(_ask_leave)
	$Confirm/Box/Buttons/YesButton.pressed.connect(_leave)
	$Confirm/Box/Buttons/NoButton.pressed.connect(_close_confirm)
	_settings.closed.connect(func() -> void: _menu.show())
	_hide_all()


func _hide_all() -> void:
	visible = false
	_menu.hide()
	_settings.hide()
	_confirm.hide()


func is_open() -> bool:
	return visible


func open() -> void:
	if night.ended or visible:
		return
	Sfx.ui(Sfx.TAP)
	visible = true
	_menu.show()
	get_tree().paused = true


func close() -> void:
	Sfx.ui(Sfx.BACK)
	_hide_all()
	get_tree().paused = false


func _open_settings() -> void:
	Sfx.ui(Sfx.TAP)
	_menu.hide()
	_settings.show()


func _ask_leave() -> void:
	Sfx.ui(Sfx.TAP)
	_menu.hide()
	_confirm.show()


func _close_confirm() -> void:
	Sfx.ui(Sfx.BACK)
	_confirm.hide()
	_menu.show()


func _leave() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/Title.tscn")


## Android's back button: one step back.
func back() -> void:
	var result := get_node(result_path) as ResultCard
	if result.visible:
		result.to_title()
	elif not visible and (get_node(hud_path) as Hud).close_card():
		Sfx.ui(Sfx.BACK)
	elif _confirm.visible:
		_close_confirm()
	elif _settings.visible:
		_settings.close()
	elif visible:
		close()
	else:
		open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		open()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("android"):
			open()
