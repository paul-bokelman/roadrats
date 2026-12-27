class_name OwnMusic
## The owner's tracks: whatever was dropped into audio/music/own/. Godot doesn't import that folder, so no build has them.

const FOLDER := "res://audio/music/own"


## By name.
static func all(folder := FOLDER) -> Array[AudioStream]:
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
