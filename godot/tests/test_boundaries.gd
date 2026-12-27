extends TestSuite
## Who may do what: the rules in docs/ARCHITECTURE.md that keep the systems apart, as far as a machine can check them.
## A failure here means the code reaches round a system. Fix the code; an exception needs its reason beside it.

## Signals that wait for a listener: the building blocks', the network's and the voice's, for the player and the game flow
## to come. Take them off as somebody listens (the test asks for it), and keep it empty then.
const UNLISTENED: Array[StringName] = [&"dropped", &"taken",
	&"swung", &"coupled", &"engine_turned", &"horn", &"handbrake_pulled",   # (the rig's: SoundWiring.hear)
	&"impact", &"broke", &"floored", &"acts"]     # (Thing's, Things', Hands': for the rules and the tiger; Tiger's: the sound asks for it by name)
## Actions nothing reads yet: they wait for the player. The test asks to take them off once they are read.
const UNREAD: Array[StringName] = [
	&"mute_mic",
]
## Where the player's buttons are read. The player's own reader gets a line here; everybody else asks him.
const READS_INPUT: Array[String] = [
	"res://ui/",                            # the interface's own ui_ actions
	"res://net/voice/voice_chat.gd",        # the talk key works without a body
	"res://characters/player_input.gd",     # the player's
]
## Everything else is a model from the kit. (sets/ is not checked: it draws with SetKit.)
const BUILDS_MESHES: Array[String] = [
	"res://world/",                         # the land and the road are made from the run's seed
	"res://events/bridge_look.gd",          # the bridge's kit pieces, many of each: planks leave it one by one
	"res://truck/track/",                   # the test track is a road made from numbers
]
const READ := "\\bInput\\.(?:is_action|get_vector|get_axis|get_action)|\\.is_action(?:_pressed|_released)?\\("


func test_groups_belong_to_one_class() -> void:
	_only_in("&?\"ui_screens\"", ["res://ui/kit/ui_screen.gd"], "use UiScreen.SCREENS")
	_only_in("&?\"ladders\"", ["res://core/components/ladder.gd"], "ask Ladder.near()")
	_only_in("&?\"drops\"", ["res://world/drop.gd"], "use Drop.GROUP")
	_only_in("&?\"ravine_decks\"", ["res://world/ravine_deck.gd"], "use RavineDeck.GROUP")
	_only_in("&?\"hand_rails\"", ["res://hands/hand_rail.gd"], "use HandRail.GROUP")
	_only_in("&?\"the_truck\"", ["res://truck/truck.gd"], "ask Truck.here()")


func test_systems_call_each_other_by_type() -> void:
	_only_in("\\.(?:call|get|set)\\(&\"|\\bhas_method\\(|\\bhas_signal\\(", ["res://net/", "res://audio/"],
			"cast it to its class and use that (only the network, and Audio's two kinds of player, go by name)")


func test_the_network_stays_in_net() -> void:
	_only_in("@rpc|\\.rpc(?:_id)?\\(|\\bmultiplayer\\b|multiplayer_authority|MultiplayerPeer|\\bpeer(?:_id)?\\b", ["res://net/"],
			"use Net.ask_host, Net.tell_all, Net.tell, Synced.make() and NetPlayer.id")


func test_buttons_are_read_in_one_place() -> void:
	_only_in(READ, READS_INPUT, "ask the player what he wants to do")
	var own := RegEx.create_from_string("&\"(?!ui_)\\w+\"")
	var read := RegEx.create_from_string(READ)
	for file: String in SourceFiles.game_scripts():
		if file.begins_with("res://ui/"):
			for line: String in SourceFiles.code(file):
				check(read.search(line) == null or own.search(line) == null, "%s reads a button of the game: only ui_ actions belong here" % file)


func test_every_button_does_something() -> void:
	var read := RegEx.create_from_string(READ)
	var named := RegEx.create_from_string("&\"(\\w+)\"")
	var used: Dictionary[String, bool] = {}
	for file: String in SourceFiles.game_scripts():
		for line: String in SourceFiles.code(file):
			if read.search(line) != null:
				for found: RegExMatch in named.search_all(line):
					used[found.get_string(1)] = true
	var project := ConfigFile.new()
	eq(project.load("res://project.godot"), OK, "project.godot")
	for action: String in project.get_section_keys("input"):
		if StringName(action) in UNREAD:
			check(not used.has(action), "'%s' is read now: take it off UNREAD" % action)
			continue
		check(used.has(action), "nothing reads the action '%s': the settings screen would offer a key that does nothing" % action)


func test_meshes_come_from_the_kit() -> void:
	_only_in("\\bSurfaceTool\\.new\\(|\\b(?!Navigation)\\w*Mesh\\.new\\(", BUILDS_MESHES, "make it a kit piece (tools/kit)")


func test_nothing_searches_the_tree_every_step() -> void:
	var function := RegEx.create_from_string("^(?:static )?func (\\w+)")
	var search := RegEx.create_from_string("\\b(?:find_children|get_nodes_in_group)\\(")
	for file: String in SourceFiles.game_scripts():
		var inside := ""
		var number := 0
		for line: String in SourceFiles.code(file):
			number += 1
			var begins := function.search(line)
			if begins != null:
				inside = begins.get_string(1)
			check(inside not in ["_process", "_physics_process", "step"] or search.search(line) == null,
					"%s:%d searches the tree in %s: search once and keep what you found" % [file, number, inside])


func test_whatever_the_network_calls_exists() -> void:
	var told := RegEx.create_from_string("\\bNet\\.(ask_host|tell_all|tell)\\([^&]*&\"(\\w+)\"")
	var function := RegEx.create_from_string("^func (\\w+)")
	var known: Dictionary[String, bool] = {}
	for file: String in SourceFiles.game_scripts():
		for line: String in SourceFiles.code(file):
			var found := function.search(line)
			if found != null:
				known[found.get_string(1)] = true
	for file: String in SourceFiles.game_scripts():
		for line: String in SourceFiles.code(file):
			for call_it: RegExMatch in told.search_all(line):
				var method := call_it.get_string(2)
				check(known.has(method), "%s: Net.%s calls %s(), which no script has" % [file, call_it.get_string(1), method])
				check(call_it.get_string(1) != "ask_host" or method.begins_with("ask_"), "%s: %s() can't be asked for: its name must start with ask_" % [file, method])


## By name only, so a signal that shares its name with another may still slip through.
func test_every_signal_has_a_listener() -> void:
	var declared := RegEx.create_from_string("^signal (\\w+)")
	var heard := RegEx.create_from_string("\\b(\\w+)\\.connect\\(|\\bawait [^#]*?\\b(\\w+)\\s*$")
	var listened: Dictionary[String, bool] = {}
	for file: String in SourceFiles.game_scripts():
		for line: String in SourceFiles.code(file):
			for found: RegExMatch in heard.search_all(line):
				listened[found.get_string(1) + found.get_string(2)] = true
	for file: String in SourceFiles.game_scripts():
		for line: String in SourceFiles.code(file):
			var found := declared.search(line)
			if found != null:
				var called := found.get_string(1)
				if StringName(called) in UNLISTENED:
					check(not listened.has(called), "somebody listens to '%s' now: take it off UNLISTENED" % called)
					continue
				check(listened.has(called), "%s: nobody listens to '%s': delete it" % [file, called])


func test_numbers_have_their_file() -> void:
	for file: String in SourceFiles.ending(["_tuning.gd"]):
		var used := 0
		for path: String in SourceFiles.ending([".tres"], file.get_base_dir()):
			if FileAccess.get_file_as_string(path).contains(file):
				used += 1
				check(load(path) != null and (load(path) as Resource).get_script() == load(file), "%s does not load as %s" % [path, file.get_file()])
		check(used > 0, "%s has no .tres beside it: its numbers can't be tuned" % file)


func test_content_lies_in_its_kinds_folder() -> void:
	for kind: StringName in Content.KINDS:
		var folder := Content.KINDS[kind]
		check(DirAccess.dir_exists_absolute(folder), "%s, the folder for every %s, is missing" % [folder, kind])
		for file: String in DirAccess.get_files_at(folder):
			var def := load(folder.path_join(file)) as Def if file.ends_with(".tres") else null
			var type := (def.get_script() as Script).get_global_name() if def != null else &""
			eq(type, StringName(String(kind).capitalize() + "Def"), "%s/%s: what it is" % [folder, file])
	for file: String in SourceFiles.ending([".tres"]):
		if file.get_base_dir().get_file() == "defs":
			check(file.get_base_dir() in Content.KINDS.values(), "%s: no kind in Content.KINDS has this folder, so nobody finds it" % file)


## allowed: files, or folders with a slash at the end.
func _only_in(pattern: String, allowed: Array[String], instead: String) -> void:
	var expression := RegEx.create_from_string(pattern)
	for file: String in SourceFiles.game_scripts():
		if allowed.any(func(place: String) -> bool: return file == place or place.ends_with("/") and file.begins_with(place)):
			continue
		var number := 0
		for line: String in SourceFiles.code(file):
			number += 1
			var found := expression.search(line)
			check(found == null, "%s:%d has %s: %s" % [file, number, found.get_string() if found != null else "", instead])
