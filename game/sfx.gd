extends Node
## The game's sound cues (the autoload "Sfx"): each cue names one or more imported clips in assets/audio/; a cue with
## several clips plays one at random with a slight change of pitch, so repeats never sound like a loop. UI cues play on
## the UI bus, world cues on the SFX bus from their place in the world. Holds no game state.

const TAP := "tap"
const DULL := "dull"
const BACK := "back"
const GATHER_WOOD := "gather_wood"
const GATHER_STONE := "gather_stone"
const FEED := "feed"
const BRAND := "brand"
const SCARE := "scare"
const HURT := "hurt"
const GROWL := "growl"
const STEP := "step"
const WIN := "win"
const LOSE := "lose"
const WASH := "wash"
const BUILD_TORCH := "build_torch"
const BUILD_WALL := "build_wall"
const CHOP := "chop"
const STRIKE := "strike"
const CRAFT := "craft"
const CRUMBLE := "crumble"
const STAR := "star"

## cue -> [clip paths, volume_db, pitch spread]
const A := "res://assets/audio/"
const CUES := {
	"tap": [[A + "fs_528561_Soft-UI-Button-Click.wav"], 2.0, 0.05],
	# The same click, low and quiet: the button can't act right now.
	"dull": [[A + "fs_528561_Soft-UI-Button-Click.wav"], -6.0, -0.3],
	"back": [[A + "fs_833628_Exit.wav"], 8.0, 0.0],
	"gather_wood": [[A + "fs_161592_Wooden-log-falling.wav"], -4.0, 0.12],
	"gather_stone": [[A + "fs_530354_Stone.wav", A + "fs_574449_Pushing-Large-Stones-Down-Shoreline-on-S.wav",
		A + "fs_574450_Pushing-Large-Stones-Down-Shoreline-on-S.wav"], -2.0, 0.08],
	"feed": [[A + "fs_260554_Basic-Fire-whoosh.wav"], 0.0, 0.06],
	"brand": [[A + "fs_676470_Lighter-Medium.wav"], 0.0, 0.05],
	"scare": [[A + "fs_260555_Basic-Fire-Whoosh-2.wav"], 2.0, 0.08],
	"hurt": [[A + "fs_547344_Ouch.wav", A + "fs_222501_Person-Knocked-Down.wav", A + "fs_273922_Hurt1-Ahh.wav"], -2.0, 0.05],
	"growl": [[A + "fs_398254_Low-and-Short-Monster-Growl-or-Purr.wav", A + "fs_340162_Short-Monster-Roar.wav",
		A + "fs_77637_growl6.wav"], -9.0, 0.1],
	"step": [[A + "fs_488074_Footsteps_Grass_Single_03.wav", A + "fs_390760_FX_001_footstep_grass_l.wav",
		A + "fs_487858_Footsteps_Grass_Single_01.wav", A + "fs_421135_Footstep_Grass_5.wav"], -2.0, 0.1],
	"win": [[A + "fs_635665_Achievment-Chimes.wav"], 8.0, 0.0],
	"lose": [[A + "fs_155660_cig_extinguish.wav"], -2.0, 0.0],
	"wash": [[A + "fs_212143_SPLASH-by-blaukreuz.wav"], -12.0, 0.08],
	"build_torch": [[A + "fs_108617_Thud-dry.wav"], -3.0, 0.06],
	"build_wall": [[A + "fs_44240_StackingStones.wav"], 2.0, 0.06],
	"chop": [[A + "fs_536736_Chop.wav", A + "fs_240804_Woodcutting.wav"], 0.0, 0.08],
	"strike": [[A + "fs_431019_Stone-hit.wav", A + "fs_240801_Pickaxe-mining-stone.wav"], 0.0, 0.08],
	"craft": [[A + "fs_337816_hammer-v1.wav"], -2.0, 0.0],
	"crumble": [[A + "fs_829103_caving-in.wav"], 0.0, 0.05],
	"star": [[A + "fs_717771_victory-chime.wav"], -10.0, 0.0],
}

var _cache := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 4242
	GameSettings.ensure_loaded()


func _clip(cue: String) -> AudioStream:
	if not CUES.has(cue):
		return null
	var paths: Array = CUES[cue][0]
	var path: String = paths[_rng.randi_range(0, paths.size() - 1)]
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


func _setup(player: Node, cue: String) -> bool:
	var stream := _clip(cue)
	if stream == null:
		return false
	var spread: float = CUES[cue][2]
	player.set("stream", stream)
	player.set("volume_db", float(CUES[cue][1]))
	# A negative spread is a fixed pitch shift (the dull tap); a positive one a random spread.
	var pitch := 1.0 + spread if spread < 0.0 else 1.0 + _rng.randf_range(-spread, spread)
	player.set("pitch_scale", pitch)
	return true


## A UI sound, heard the same everywhere.
func ui(cue: String) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = &"UI"
	if not _setup(p, cue):
		p.free()
		return
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A UI sound at a chosen pitch (a rising run of chimes).
func ui_pitched(cue: String, pitch: float) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = &"UI"
	if not _setup(p, cue):
		p.free()
		return
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A world sound from a place in the world.
func at(cue: String, where: Vector3, parent: Node = null) -> void:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"SFX"
	p.unit_size = 6.0
	p.max_distance = 45.0
	if not _setup(p, cue):
		p.free()
		return
	var host := parent if parent != null else get_tree().current_scene
	if host == null:
		p.free()
		return
	host.add_child(p)
	p.global_position = where
	p.finished.connect(p.queue_free)
	p.play()
