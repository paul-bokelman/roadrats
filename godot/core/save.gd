class_name Save
## Versioned JSON files in one folder. The game uses PLAYER_DIR; tests must give a temporary folder instead.
## A file that can't be read is set aside as <name>.unreadable.json, never overwritten.

const PLAYER_DIR := "user://"

var _dir: String


func _init(dir: String) -> void:
	_dir = dir


## Written beside the real file first, so a crash halfway leaves the old one whole.
func write(name: String, version: int, data: Dictionary) -> bool:
	var draft := path(name) + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		push_warning("Can't save %s: %s" % [name, error_string(FileAccess.get_open_error())])
		return false
	var stored := file.store_string(JSON.stringify({"version": version, "data": data}, "\t"))
	file.close()
	return stored and DirAccess.rename_absolute(draft, path(name)) == OK


## The saved data, or {} if there is none. `upgrades[0]` turns version 1 data into version 2, and so on:
## each takes a Dictionary and returns one. Whenever the version goes up, add one.
func read(name: String, version: int, upgrades: Array[Callable] = []) -> Dictionary:
	assert(upgrades.size() == version - 1, "one upgrade is needed for each version after the first")
	if not exists(name):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path(name))) != OK or not json.data is Dictionary:
		set_aside(name)
		return {}
	var envelope: Dictionary = json.data
	var reader := PlainReader.new(envelope)
	var found := reader.whole("version", 1, version)
	if not reader.ok or not envelope.get("data") is Dictionary:
		set_aside(name)
		return {}
	var data: Dictionary = envelope["data"]
	for upgrade: Callable in upgrades.slice(found - 1):
		data = upgrade.call(data)
	return data


func exists(name: String) -> bool:
	return FileAccess.file_exists(path(name))


func erase(name: String) -> void:
	if exists(name):
		DirAccess.remove_absolute(path(name))


func set_aside(name: String) -> void:
	push_warning("%s can't be read; it was set aside" % path(name))
	DirAccess.rename_absolute(path(name), path(name + ".unreadable"))


func path(name: String) -> String:
	return _dir.path_join(name + ".json")
