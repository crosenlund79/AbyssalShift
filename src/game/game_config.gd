class_name GameConfig
extends RefCounted
## Operation 001 tuning: `res://config/operation.cfg` (a ConfigFile), read once.
## An exported game reads `operation.cfg` next to the executable instead when
## it is there (edit it and restart; no rebuild).
## Every value has a default here, so a missing key or file never breaks the
## game. Callers ask by section and key: GameConfig.num("rov", "speed", 1.8).

const PATH := "res://config/operation.cfg"

static var _cf: ConfigFile


static func file() -> ConfigFile:
	if _cf == null:
		_cf = ConfigFile.new()
		var path := PATH
		if not OS.has_feature("editor"):
			var beside := OS.get_executable_path().get_base_dir().path_join("operation.cfg")
			if FileAccess.file_exists(beside):
				path = beside
		var err := _cf.load(path)
		if err != OK:
			push_warning("GameConfig: %s not loaded (%d); using defaults." % [path, err])
	return _cf


static func num(section: String, key: String, default: float) -> float:
	return float(file().get_value(section, key, default))


static func text(section: String, key: String, default: String) -> String:
	return str(file().get_value(section, key, default))


## Wildlife scaling for a site key ("A", "B", "C"): density, encounters, activity.
static func wildlife(site_key: String, key: String) -> float:
	return clampf(num("wildlife." + site_key, key, 1.0), 0.0, 5.0)
