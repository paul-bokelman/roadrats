class_name SoundLibrary
extends RefCounted
## Finds sounds by id in one folder of assets/audio. The id is the file's name; name_1.ogg, name_2.ogg... are takes of
## the sound `name`. There is nothing to register.

var _paths: Dictionary[StringName, PackedStringArray] = {}
var _takes: Dictionary[StringName, Array] = {}   ## loaded on first use


func _init(folder: String) -> void:
	for file: String in ResourceLoader.list_directory(folder):
		if file.get_extension() != "ogg":
			continue
		var id := id_of(file)
		var paths: PackedStringArray = _paths.get(id, PackedStringArray())
		paths.append(folder.path_join(file))
		_paths[id] = paths


static func id_of(file: String) -> StringName:
	var file_name := file.get_file().get_basename()
	var parts := file_name.rsplit("_", true, 1)
	return StringName(parts[0] if parts.size() > 1 and parts[1].is_valid_int() else file_name)


func ids() -> Array[StringName]:
	return _paths.keys()


func has(id: StringName) -> bool:
	return _paths.has(id)


## Every take of a sound; empty if there is no such sound.
func takes(id: StringName) -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	if _takes.has(id):
		found.assign(_takes[id])
		return found
	for path: String in _paths.get(id, PackedStringArray()):
		found.append(load(path) as AudioStream)
	_takes[id] = found
	return found


func pick(id: StringName) -> AudioStream:
	return takes(id).pick_random()
