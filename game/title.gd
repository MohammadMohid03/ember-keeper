extends Control
## The title screen: PLAY opens the night select (nights 1 to 3; a night opens once the one before it has been
## survived, and each shows the best stars won on it), SETTINGS opens the settings. Android's back button closes what
## is open, and on the title itself asks before quitting.

@onready var _settings: SettingsPanel = $SettingsPanel
@onready var _confirm: Control = $Confirm
@onready var _menu: Control = $Menu
@onready var _select: Control = $NightSelect


func _ready() -> void:
	get_tree().paused = false
	GameSettings.ensure_loaded()
	GameProgress.ensure_loaded()
	$Menu/PlayButton.pressed.connect(_open_select)
	$Menu/SettingsButton.pressed.connect(_open_settings)
	$Confirm/Box/Buttons/YesButton.pressed.connect(func() -> void: get_tree().quit())
	$Confirm/Box/Buttons/NoButton.pressed.connect(_close_confirm)
	$NightSelect/Box/BackButton.pressed.connect(_close_select)
	for n in range(1, GameProgress.NIGHTS + 1):
		var b := get_node("NightSelect/Box/Nights/Night%d/Button" % n) as Button
		b.pressed.connect(_play.bind(n))
	_settings.closed.connect(func() -> void: _menu.show())
	_settings.hide()
	_confirm.hide()
	_select.hide()
	_show_from_arguments()


## `-- -show nights|settings|quit` opens that screen at once (looking at a menu without tapping to it).
func _show_from_arguments() -> void:
	var args := OS.get_cmdline_user_args()
	var k := args.find("-show")
	if k == -1 or k + 1 >= args.size():
		return
	match args[k + 1]:
		"nights":
			_open_select()
		"settings":
			_open_settings()
		"quit":
			_menu.hide()
			_confirm.show()


## A menu open over the island: the island dims behind it, and the game's name steps aside.
func _process(_delta: float) -> void:
	var over := not _menu.visible
	$Dim.visible = over
	$Logo.visible = not over


func _refresh_select() -> void:
	for n in range(1, GameProgress.NIGHTS + 1):
		var box := get_node("NightSelect/Box/Nights/Night%d" % n) as Control
		var open := GameProgress.is_open(n)
		var best := GameProgress.best_of(n)
		(box.get_node("Button") as NightCard).open = open
		(box.get_node("Stars") as StarRow).earned = best
		(box.get_node("Stars") as StarRow).visible = open
		var note := box.get_node("Note") as Label
		if not open:
			note.text = "LOCKED"
		elif best > 0:
			note.text = "BEST %d/3" % best
		else:
			note.text = "NOT YET SURVIVED"


func _open_select() -> void:
	Sfx.ui(Sfx.TAP)
	_refresh_select()
	_menu.hide()
	_select.show()


func _close_select() -> void:
	Sfx.ui(Sfx.BACK)
	_select.hide()
	_menu.show()


func _play(night: int) -> void:
	if not GameProgress.is_open(night):
		Sfx.ui(Sfx.DULL)
		return
	Sfx.ui(Sfx.TAP)
	Scenarios.load_scenario(GameProgress.NIGHT_SCENARIO[night - 1])


func _open_settings() -> void:
	Sfx.ui(Sfx.TAP)
	_menu.hide()
	_settings.show()


func _close_confirm() -> void:
	Sfx.ui(Sfx.BACK)
	_confirm.hide()
	_menu.show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _confirm.visible:
			_close_confirm()
		elif _settings.visible:
			_settings.close()
		elif _select.visible:
			_close_select()
		else:
			Sfx.ui(Sfx.TAP)
			_menu.hide()
			_confirm.show()
