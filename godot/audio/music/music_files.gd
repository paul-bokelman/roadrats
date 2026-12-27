class_name MusicFiles
extends RefCounted
## The music on disk: godot/audio/music/<group>_<n>.ogg, in the order of their numbers (docs/MUSIC.md).

const FOLDER := "res://audio/music"
const OWN := FOLDER + "/own"               ## the owner's tracks: Godot doesn't import them, so no build has them


## All of a group, 1 first.
static func numbered(group: StringName) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	while ResourceLoader.exists("%s/%s_%d.ogg" % [FOLDER, group, out.size() + 1]):
		out.append(one("%s_%d" % [group, out.size() + 1]))
	if out.is_empty():
		push_error("MusicFiles: no music called '%s'" % group)
	return out


static func one(called: String) -> AudioStream:
	return load("%s/%s.ogg" % [FOLDER, called]) as AudioStream


## Whatever was dropped into own/, by name.
static func own(folder := OWN) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	if not DirAccess.dir_exists_absolute(folder):
		return out
	var files := DirAccess.get_files_at(folder)
	files.sort()
	for file: String in files:
		if file.get_extension().to_lower() == "ogg":
			var stream := AudioStreamOggVorbis.load_from_file(folder.path_join(file))
			if stream != null:
				stream.resource_name = file.get_basename()
				out.append(stream)
	return out
