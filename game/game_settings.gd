class_name GameSettings
extends RefCounted
## The player's settings (volumes and how fast a drag turns the camera), kept in user://settings.cfg.

const PATH := "user://settings.cfg"
const BUSES: Array[String] = ["UI", "SFX", "Ambience"]

static var look_speed := 1.0
static var volumes := {"UI": 0.8, "SFX": 0.9, "Ambience": 0.7}
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		look_speed = float(cfg.get_value("controls", "look_speed", look_speed))
		for bus in BUSES:
			volumes[bus] = float(cfg.get_value("audio", bus, volumes[bus]))
	apply_audio()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "look_speed", look_speed)
	for bus in BUSES:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.save(PATH)


static func apply_audio() -> void:
	for bus in BUSES:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(volumes[bus]), 0.0001)))
