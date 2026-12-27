extends TestSuite
## How the code is written: the rules in docs/ARCHITECTURE.md that a machine can check. A failure here means the code has
## drifted from them. Which system may do what is in test_boundaries.gd.

const MAX_LINES := 450                                                        ## "about 400"
static var _TAKE := RegEx.create_from_string("_\\d+$")  ## name_1.ogg, name_2.ogg are takes of name
## Sounds allowed to wait for their use: the player's. Take them off as he plays them, and keep it empty then.
const UNPLAYED_SOUNDS: Array[String] = []
const AUTOLOADS := ["App", "Audio", "Net", "Settings"]


func test_scripts_stay_small() -> void:
	for file: String in SourceFiles.scripts():
		var lines := FileAccess.get_file_as_string(file).count("\n")
		check(lines <= MAX_LINES, "%s has %d lines: it is doing more than one job, split it" % [file, lines])


func test_everything_is_typed() -> void:
	var untyped_var := RegEx.create_from_string("^\\s*(?:@\\w+(?:\\([^)]*\\))?\\s+)*(?:static\\s+)?var\\s+\\w+\\s*(?:=[^=]|$)")
	var untyped_func := RegEx.create_from_string("^\\s*(?:static\\s+)?func\\s+\\w+\\s*\\([^)]*\\)\\s*:")
	for file: String in SourceFiles.scripts():
		var number := 0
		for line: String in FileAccess.get_file_as_string(file).split("\n"):
			number += 1
			if untyped_var.search(line) != null:
				check(false, "%s:%d a variable without a type" % [file, number])
			elif untyped_func.search(line) != null and not line.contains("func _init("):
				check(false, "%s:%d a function without a return type" % [file, number])


func test_nothing_reaches_across_the_tree() -> void:
	var reach := RegEx.create_from_string("(?:get_node(?:_or_null)?\\(\\s*\"|\\$\"?)(?:\\.\\./|/root/)")
	for file: String in SourceFiles.scripts():
		var number := 0
		for line: String in FileAccess.get_file_as_string(file).split("\n"):
			number += 1
			check(reach.search(line) == null, "%s:%d reaches another part of the tree by path: use a signal, an export or a group" % [file, number])


func test_only_the_agreed_autoloads_exist() -> void:
	var found: Array[String] = []
	for property: Dictionary in ProjectSettings.get_property_list():
		var name: String = property.name
		if name.begins_with("autoload/"):
			found.append(name.trim_prefix("autoload/"))
	found.sort()
	eq(found, AUTOLOADS, "autoloads")


## The interface's sounds are in assets/audio, all others in audio/sounds, by group.
func test_every_sound_played_exists() -> void:
	var known: Dictionary[String, bool] = {}
	var folders: Array[String] = ["res://assets/audio/sfx"]
	for group: String in DirAccess.get_directories_at("res://audio/sounds"):
		folders.append("res://audio/sounds/" + group)
	for folder: String in folders:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".ogg"):
				known[_TAKE.sub(file.get_basename(), "")] = true
	var call := RegEx.create_from_string("Audio\\.(?:play|loop|hero)\\(&\"(\\w+)\"(?: if .+? else &\"(\\w+)\")?")
	for file: String in SourceFiles.scripts():
		if file.get_file().begins_with("test_"):
			continue
		for found: RegExMatch in call.search_all(FileAccess.get_file_as_string(file)):
			for id: String in [found.get_string(1), found.get_string(2)]:
				check(id == "" or known.has(id), "%s plays '%s', which is in neither assets/audio nor audio/sounds" % [file, id])


## The other way round, for assets/audio (the library in audio/sounds is made ahead of what plays it). Takes count as one sound.
func test_every_sound_is_played() -> void:
	var named := RegEx.create_from_string("&\"(\\w+)\"")
	var played: Dictionary[String, bool] = {}
	for file: String in SourceFiles.ending([".gd", ".tres"]):
		if file.get_file().begins_with("test_"):
			continue
		for line: String in FileAccess.get_file_as_string(file).split("\n"):
			if file.ends_with(".tres") or line.contains("Audio.") or line.begins_with("@export var"):  # (a thing's own sound)
				for found: RegExMatch in named.search_all(line):
					played[found.get_string(1)] = true
	for file: String in DirAccess.get_files_at("res://assets/audio/sfx"):
		var id := _TAKE.sub(file.get_basename(), "")
		check(not file.ends_with(".ogg") or played.has(id) or id in UNPLAYED_SOUNDS, "nothing plays %s: play it or delete it" % file)
	for id: String in UNPLAYED_SOUNDS:
		check(not played.has(id), "'%s' is played now: take it off UNPLAYED_SOUNDS" % id)


func test_sound_goes_through_audio() -> void:
	for file: String in SourceFiles.scripts():
		if file.begins_with("res://audio/") or file.begins_with("res://net/voice/") or file.begins_with("res://tests/"):
			continue
		check(not FileAccess.get_file_as_string(file).contains("AudioStreamPlayer"),
				"%s makes its own audio player: use Audio.play, Audio.loop or Audio.source" % file)


func test_every_system_has_its_rules_for_agents() -> void:
	for folder: String in DirAccess.get_directories_at("res://"):
		if "res://" + folder in SourceFiles.SKIP or folder == "tests":
			continue
		check(FileAccess.file_exists("res://%s/CLAUDE.md" % folder), "%s/ has no CLAUDE.md saying how to work in it" % folder)
