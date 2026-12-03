class_name SaveGame
extends RefCounted
## The single autosave slot: one JSON file in the user data folder (journal
## photos live next to it in user://journal/).

const PATH := "user://operation_save.json"
const VERSION := 1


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
		return parsed
	push_warning("SaveGame: %s is not valid; ignored." % path)
	return {}


static func erase(path := PATH) -> void:
	if exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
