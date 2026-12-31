extends Node
## The game's nights, numbered as in SCENES: which one is being played, and how one starts. This script is the autoload
## "Scenarios". Started with `-- -scenario <n>`, the game goes straight to that one, past the title.

## One scene serves every night: its Night node reads the night's tuning (tuning/scenario_<n>.tres).
const SCENES: Array[String] = ["res://scenes/Island.tscn", "res://scenes/Island.tscn", "res://scenes/Island.tscn"]

## The one being played.
var current := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var k := args.find("-scenario")
	if k != -1 and k + 1 < args.size():
		# Deferred: the first scene is not in the tree yet when an autoload becomes ready.
		load_scenario.call_deferred(args[k + 1].to_int())


func load_scenario(n: int) -> void:
	if n < 1 or n > SCENES.size():
		push_error("no night %d" % n)
		return
	current = n
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENES[n - 1])
