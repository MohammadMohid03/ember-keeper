class_name GameProgress
extends RefCounted
## What the player has won so far, kept in user://progress.cfg: the best stars per night (0 = not yet survived).
## Night 1 is always open; a night opens once the night before it has been survived.

const PATH := "user://progress.cfg"
const NIGHTS := 3
## Which scenario plays each night (night n at index n - 1).
const NIGHT_SCENARIO: Array[int] = [1, 3, 2]

static var best := {}
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	best = {}
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for n in range(1, NIGHTS + 1):
			best[n] = int(cfg.get_value("best", str(n), 0))


static func best_of(night: int) -> int:
	ensure_loaded()
	return int(best.get(night, 0))


static func is_open(night: int) -> bool:
	return night <= 1 or best_of(night - 1) > 0


## Stars for a dawn reached with this much fuel left (share of a full fire): 3 from 60%, 2 from 30%, else 1.
static func stars_for(fuel_share: float) -> int:
	if fuel_share >= 0.6:
		return 3
	if fuel_share >= 0.3:
		return 2
	return 1


## Keeps the night's stars if they beat the best. Returns true when they did.
static func record(night: int, stars: int) -> bool:
	ensure_loaded()
	if stars <= best_of(night):
		return false
	best[night] = stars
	var cfg := ConfigFile.new()
	for n in best:
		cfg.set_value("best", str(n), best[n])
	cfg.save(PATH)
	return true
