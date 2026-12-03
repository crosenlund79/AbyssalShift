class_name SaveGame
extends RefCounted
## The single autosave slot: one JSON file in the user data folder (journal
## photos live next to it in user://journal/). Graphics settings live apart
## in user://settings.cfg (GraphicsSettings).
##
## Version 2 (Operation 002) adds the economy, assignments and logistics.
## A version 1 save (Operation 001) is migrated on reading: its site, time,
## equipment, pending deliveries, journal, samples, ROV and silent running
## carry over unchanged (journal species ids did not change); the operation
## starts with the initial funds, no assignments and no transport booked.

const PATH := "user://operation_save.json"
const VERSION := 2


static func exists(path := PATH) -> bool:
	return FileAccess.file_exists(path)


static func write(data: Dictionary, path := PATH) -> bool:
	data["version"] = VERSION
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveGame: cannot write %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


static func read(path := PATH) -> Dictionary:
	if not exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return migrate(parsed)
	push_warning("SaveGame: %s is not valid; ignored." % path)
	return {}


static func erase(path := PATH) -> void:
	if exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Bring an older save up to VERSION (pure; also used by the logic checks).
static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	if v < 2:
		d["economy"] = {}          # Economy.from_dict({}) -> initial funds
		d["assignments"] = {}
		d["logistics"] = {}
		d["rov_order"] = ""
		d["migrated_from"] = v
		d["version"] = 2
	return d
