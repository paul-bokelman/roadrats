extends TestSuite
## Every word can be read: with the longest texts there are, in the smallest window, nothing leaves the screen, nothing makes a
## screen wider than it should be, and no words are cut off. A new question, screen or message gets a line here.

const LONG_NAME := "Wolfeschlegelstein"          ## (names are cut to NetTuning.name_length)

var _name := LONG_NAME.left(NetSession.TUNING.name_length)
var _window := Vector2i.ZERO


## Without a window the engine's is square.
func _enter_tree() -> void:
	_window = get_window().size
	get_window().size = Vector2i(1280, 720)


func _exit_tree() -> void:
	get_window().size = _window


func test_every_screen_as_it_opens() -> void:
	for file: String in DirAccess.get_files_at("res://ui/screens"):
		if file.ends_with(".tscn"):
			var screen := await _open("res://ui/screens".path_join(file))
			for tabs: Node in screen.find_children("*", "UiTabs", true, false):
				for page in tabs.get_child_count():
					(tabs as UiTabs).turn_to(page)
					await _fits(screen, "%s, page %d" % [file, page + 1])
			await _fits(screen, file)
			await _shut()


## Each question is asked by the screen that asks it, so its real words are tried.
func test_every_question() -> void:
	var pause := await _open("res://ui/screens/pause_menu.tscn")
	(pause.get_node(^"%Menu") as UiMenu).chosen.emit(&"leave")
	await _question("leaving")
	var settings := await _open("res://ui/screens/settings_screen.tscn") as SettingsScreen
	settings._ask_reset()
	await _question("resetting")
	settings = await _open("res://ui/screens/settings_screen.tscn") as SettingsScreen
	Settings.renderer = RendererChoice.Kind.BASIC
	settings.offer_restart("forward_plus")
	await _question("restarting")
	Settings.renderer = RendererChoice.Kind.FULL


func test_lists_of_friends_short_and_long() -> void:
	for count: int in [1, 3, 4, 9, 60]:
		var friends: Dictionary[StringName, String] = {}
		for i in count:
			friends[StringName(str(i))] = "%s the %dth of his name" % [LONG_NAME, i]      # (a Steam name can be 32 letters)
		var join := await _open("res://ui/screens/join_screen.tscn") as JoinScreen
		join.show_friends(friends)
		await _fits(join, "%d friends to join" % count)
		await _shut()
		var invite := await _open("res://ui/screens/invite_screen.tscn") as InviteScreen
		(invite.get_node(^"%Scroll") as Control).show()
		(invite.get_node(^"%ByAddress") as Control).hide()
		invite.show_friends(friends)
		await _fits(invite, "%d friends to invite" % count)
		await _shut()
	var by_address := await _open("res://ui/screens/invite_screen.tscn") as InviteScreen
	(by_address.get_node(^"%Address") as Label).text = "100.108.114.151  or  192.168.178.120  or  172.16.100.100"
	await _fits(by_address, "addresses")
	await _shut()


func test_long_messages() -> void:
	var screen := await _open("res://ui/screens/join_screen.tscn")
	var hud := await _hud()
	for message: String in ["Hello", "No answer. Check the address, that they are hosting, and that nothing blocks the game.",
			"Friends can't join this time. Steam couldn't open a lobby (error 16). Check your connection and try again.",
			"Not the same version of the game. You have 1234567 and they have 7654321. Both of you: git pull, and undo or push your local changes."]:
		screen.say(message)
		await _fits(screen, message)
		hud.say(message)
		await _fits(hud, message)
	await _shut()
	hud.free()


func test_the_hud_at_its_fullest() -> void:
	var hud := await _hud()
	hud.show_carried("The heaviest spare wheel", 1234567)
	hud.show_trip(0.0, 0.0, false, 1234567, "", 0.0)
	hud.show_title("Dead Horse Valley", "one statue for the buyer, by sundown")
	await get_tree().create_timer(3.0).timeout
	hud.show_countdown(30, "Waiting for %s" % _name)
	hud.say("%s is driving off: get on the truck!" % _name)
	Hud._taught.clear()                    # (the longest teaching tape, with its key, takes the notice's place)
	hud.teach(&"fit", "The ropes are working loose: stop and tighten", &"use")
	for id in 3:
		hud.set_member(id, _name)
		hud.set_talking(id, true)
	hud.show_held([UiKeyLine.make("Blow the horn", &"punch"), UiKeyLine.make("Drop", &"throw"), UiKeyLine.make("Throw", &"throw", true)])
	hud.show_prompt([UiKeyLine.make("Locked: ask the driver", &"use"), UiKeyLine.make("Grab", &"reach")])
	await _fits(hud, "the whole HUD")
	var parts: Array[Control] = []
	for part: String in ["%Crew", "%Carry", "%Prompt", "%Countdown", "%Notice", "%Trip", "%Title"]:
		parts.append(hud.get_node(part) as Control)
	for i in parts.size():
		for j in i:
			check(not parts[i].get_global_rect().intersects(parts[j].get_global_rect()), "%s lies over %s" % [parts[i].name, parts[j].name])
	hud.free()


func test_the_longest_receipt() -> void:
	var results := await _open("res://ui/screens/results_screen.tscn") as ResultsScreen
	var ending := RunEnding.new()
	for i in 6:
		ending.lines.append(RunEnding.Line.new("Loose pieces", "Both arms and his head", 123456))
	ending.total = 1234567
	for rank: String in RunEnding.RANKS:
		if rank.length() > ending.rank.length():
			ending.rank = rank
	results.show_ending(ending, false, _name)
	await get_tree().create_timer(ResultsScreen.FIRST + ResultsScreen.EVERY * 8.0 + ResultsScreen.STAMPED + 0.4).timeout
	await _fits(results, "the longest receipt")
	await _shut()


func test_this_test_sees_what_is_wrong_in() -> void:
	var screen := await _open("res://ui/screens/pause_menu.tscn")
	var title := screen.get_node(^"%Title") as Label
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text = "Are you sure? Everything on the truck will be gone, too."
	await get_tree().process_frame
	await get_tree().process_frame
	check(not FitCheck.problems(screen, get_viewport().get_visible_rect(), LONG_NAME).is_empty(), "a title that doesn't wrap")
	await _shut()


# --- Helpers ---

func _open(path: String) -> UiScreen:
	eq(get_viewport().get_visible_rect().size, Vector2(1280, 720), "the smallest window")
	var screen := (load(path) as PackedScene).instantiate() as UiScreen
	add_child(screen)
	await get_tree().process_frame
	return screen


func _hud() -> Hud:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	await get_tree().process_frame
	return hud


## Whatever was asked, on top; then all of it goes.
func _question(what: String) -> void:
	await get_tree().process_frame
	var asked := get_tree().get_nodes_in_group(UiScreen.SCREENS).back() as UiConfirm
	check(asked != null, "%s asks" % what)
	if asked != null:
		await _fits(asked, "the question about %s" % what)
		eq((asked.get_node(^"%Title") as Label).get_line_count(), 1, "lines the question about %s takes" % what)
	await _shut()


func _shut() -> void:
	for screen: Node in get_tree().get_nodes_in_group(UiScreen.SCREENS):
		screen.queue_free()
	await get_tree().process_frame


func _fits(root: Node, what: String) -> void:
	for i in 3:                                 # (containers inside containers)
		await get_tree().process_frame
	for problem: String in FitCheck.problems(root, get_viewport().get_visible_rect(), LONG_NAME):
		check(false, "%s: %s" % [what, problem])
	check(true, what)
