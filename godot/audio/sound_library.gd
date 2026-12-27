class_name SoundLibrary
extends RefCounted
## Finds sounds by id in some folders and the folders in them. The id is the file's name; name_1.ogg, name_2.ogg... are takes
## of the sound `name`. The folder a file lies in is its group; the first group that has an id keeps it. Nothing to register.

var _paths: Dictionary[StringName, PackedStringArray] = {}
var _groups: Dictionary[StringName, StringName] = {}
var _takes: Dictionary[StringName, Array] = {}         ## loaded on first use
var _last: Dictionary[StringName, int] = {}


func _init(folders: PackedStringArray) -> void:
	for folder: String in folders:
		_look_in(folder)


func _look_in(folder: String) -> void:
	for file: String in ResourceLoader.list_directory(folder):
		if file.ends_with("/"):
			_look_in(folder.path_join(file.trim_suffix("/")))
		if file.get_extension() != "ogg":
			continue
		var id := id_of(file)
		if group(id) not in [&"", StringName(folder.get_file())]:
			continue                            # (an earlier folder has it)
		var paths: PackedStringArray = _paths.get(id, PackedStringArray())
		paths.append(folder.path_join(file))
		_paths[id] = paths
		_groups[id] = StringName(folder.get_file())


static func id_of(file: String) -> StringName:
	var file_name := file.get_file().get_basename()
	var parts := file_name.rsplit("_", true, 1)
	return StringName(parts[0] if parts.size() > 1 and parts[1].is_valid_int() else file_name)


func ids() -> Array[StringName]:
	return _paths.keys()


func has(id: StringName) -> bool:
	return _paths.has(id)


func group(id: StringName) -> StringName:
	return _groups.get(id, &"")


## Every take of a sound, in the order of their numbers; empty if there is no such sound.
func takes(id: StringName) -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	if _takes.has(id):
		found.assign(_takes[id])
		return found
	var paths := Array(_paths.get(id, PackedStringArray()))
	paths.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for path: String in paths:
		found.append(load(path) as AudioStream)
	_takes[id] = found
	return found


## Any take but the last one.
func pick(id: StringName) -> AudioStream:
	var all := takes(id)
	var which := randi() % all.size()
	if all.size() > 1 and which == _last.get(id, -1):
		which = (which + 1 + randi() % (all.size() - 1)) % all.size()
	_last[id] = which
	return all[which]
