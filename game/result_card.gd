class_name ResultCard
extends CanvasLayer
## The card at the end of a night: what happened and why, the fuel left or the time survived, RETRY and TITLE.

@export var night_path: NodePath

var night: Night

@onready var _headline: Label = $Card/Box/Headline
@onready var _line: Label = $Card/Box/Line
@onready var _stat: Label = $Card/Box/Stat
@onready var _card: PosterPanel = $Card
@onready var _stars: StarRow = $Card/Box/Stars
@onready var _next: Button = $Card/Box/Buttons/NextButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	night = get_node(night_path) as Night
	night.finished.connect(_on_finished)
	$Card/Box/Buttons/RetryButton.pressed.connect(_retry)
	$Card/Box/Buttons/NextButton.pressed.connect(_next_night)
	$Card/Box/Buttons/TitleButton.pressed.connect(to_title)


func _on_finished(result: String, why: String) -> void:
	_card.mood = PosterPanel.Mood.DAWN if result == "win" else PosterPanel.Mood.DARK
	if result == "win":
		_headline.text = "HOME" if night.tuning.last_night else "DAWN"
		_line.text = night.tuning.dawn_line if night.tuning.dawn_line != "" else "THE FIRE HELD UNTIL MORNING"
		var stars := GameProgress.stars_for(night.fire.fuel_ratio())
		var better := GameProgress.record(night.tuning.night_number, stars)
		_stat.text = "FUEL LEFT  %d     STARS %d/3%s" % [roundi(night.fire.fuel), stars, "  NEW BEST" if better else ""]
		_stars.earned = stars
		_stars.visible = true
		# The next night opens with this dawn: offer it.
		var next := night.tuning.night_number + 1
		_next.visible = next <= GameProgress.NIGHTS and GameProgress.is_open(next)
		if _next.visible and not night.tuning.last_night:
			_line.text += "\nNIGHT %d IS OPEN" % next
		Sfx.ui(Sfx.WIN)
	else:
		if why == "fire":
			_headline.text = "THE FIRE DIED"
			_line.text = "THE DARK CLOSED IN"
		else:
			_headline.text = "THE SHADES TOOK YOU"
			_line.text = "STAY IN THE LIGHT TO HEAL"
		_stars.visible = false
		_next.visible = false
		var t := roundi(night.elapsed)
		_stat.text = "SURVIVED  %d:%02d" % [t / 60, t % 60]
		Sfx.ui(Sfx.LOSE)
	# After the last night, time to watch the boat come in before the card.
	await get_tree().create_timer(5.0 if result == "win" and night.tuning.last_night else 1.4).timeout
	visible = true
	_card.modulate.a = 0.0
	_card.scale = Vector2.ONE * 0.9
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _stars.visible:
		_stars.pop_in()


func _retry() -> void:
	Sfx.ui(Sfx.TAP)
	Scenarios.load_scenario(maxi(night.scenario, 1))


func _next_night() -> void:
	Sfx.ui(Sfx.TAP)
	var next := night.tuning.night_number + 1
	Scenarios.load_scenario(GameProgress.NIGHT_SCENARIO[next - 1])


func to_title() -> void:
	Sfx.ui(Sfx.BACK)
	get_tree().change_scene_to_file("res://scenes/Title.tscn")
