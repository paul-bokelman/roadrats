extends TestSuite
## Every screen in ui/screens: opens, can be walked with the ui_* actions alone, and every control does something.

const FOLDER := "res://ui/screens"
const WAYS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]


func test_the_keys_reach_every_control_on_every_screen() -> void:
	for path: String in _screens():
		var screen := await _opened(path)
		for row: Node in screen.find_children("*", "UiRow", true, false):
			_unplug(row, "changed")              # (left and right change what they pass: another renderer asks for a restart)
		for page in _pages(screen):
			_turn(screen, page)
			await get_tree().process_frame
			await get_tree().process_frame
			var start := get_viewport().gui_get_focus_owner()
			check(start != null and screen.is_ancestor_of(start), "%s starts with a control picked" % path)
			if start:
				_walk(screen, start, path)
		await _gone(screen)


func _walk(screen: UiScreen, start: Control, path: String) -> void:
	var reached: Array[Control] = [start]
	var at := 0
	while at < reached.size():
		for way: StringName in WAYS:
			reached[at].grab_focus()
			press(way)
			var now := get_viewport().gui_get_focus_owner()
			if now and not reached.has(now):
				reached.append(now)
		at += 1
	for control: Control in _controls(screen):
		check(reached.has(control), "%s: the keys reach %s" % [path.get_file(), screen.get_path_to(control)])


func test_accept_uses_every_control_on_every_screen() -> void:
	for path: String in _screens():
		var screen := await _opened(path)
		for menu: Node in screen.find_children("*", "UiMenu", true, false):
			_unplug(menu, "chosen")
		for page in _pages(screen):
			_turn(screen, page)
			await get_tree().process_frame
			await get_tree().process_frame
			for control: Control in _controls(screen):
				check(_use(control), "%s: %s does something" % [path.get_file(), screen.get_path_to(control)])
		await _gone(screen)


func _use(control: Control) -> bool:
	control.grab_focus()
	var used := [0]
	if control is UiButton:
		if not control.get_parent() is UiMenu:   # (a menu's own wiring stays; its `chosen` is cut)
			_unplug(control, "pressed")
		(control as UiButton).pressed.connect(func() -> void: used[0] += 1)
		press(&"ui_accept")
	elif control is UiKeyRow:
		press(&"ui_accept")
		used[0] = 1 if (control as UiKeyRow).waiting else 0
		press(&"ui_cancel")
	elif control is UiRow:
		_unplug(control, "changed")
		(control as UiRow).changed.connect(func(_value: Variant) -> void: used[0] += 1)
		press(&"ui_left")
		press(&"ui_right")
	elif control is UiTextField:
		press(&"ui_accept")
		used[0] = 1 if (control as UiTextField).is_editing() else 0
	return used[0] > 0


## A screen without tabs has one page.
func _pages(screen: UiScreen) -> int:
	var tabs := _tabs(screen)
	return tabs.get_child_count() if tabs != null else 1


func _turn(screen: UiScreen, page: int) -> void:
	if _tabs(screen) != null:
		_tabs(screen).turn_to(page)


func _tabs(screen: UiScreen) -> UiTabs:
	var found := screen.find_children("*", "UiTabs", true, false)
	return found[0] as UiTabs if not found.is_empty() else null


func test_back_returns_to_the_same_place() -> void:
	var pause := await _opened("res://ui/screens/pause_menu.tscn")
	var settings_button := (pause.get_node(^"%Menu") as UiMenu).button(&"settings")
	settings_button.grab_focus()
	press(&"ui_accept")
	await get_tree().process_frame
	check(not pause.visible, "the menu makes way for settings")
	var talk := get_tree().root.find_child("PushToTalk", true, false) as UiToggle
	talk.grab_focus()
	press(&"ui_accept")
	check(Settings.push_to_talk and Net.voice.push_to_talk, "push to talk can be switched on")
	press(&"ui_accept")
	check(not Settings.push_to_talk, "and off")
	press(&"ui_cancel")
	await get_tree().process_frame
	check(pause.visible and pause.is_top(), "back comes back to the menu")
	eq(get_viewport().gui_get_focus_owner(), settings_button, "with the same button picked")
	await _gone(pause)
	check(not UiScreen.any_open(), "nothing left open")


func test_pause_stops_the_game_only_for_a_player_alone() -> void:
	var crew := await _opened("res://ui/screens/pause_menu.tscn")
	check(not get_tree().paused, "co-op goes on")
	await _gone(crew)
	var pause := (load("res://ui/screens/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	pause.stops_game = true
	add_child(pause)
	check(get_tree().paused, "alone, the game stops")
	await _gone(pause)
	check(not get_tree().paused, "and goes on after")


func test_leaving_asks_first_and_starts_on_the_safe_answer() -> void:
	var pause := await _opened("res://ui/screens/pause_menu.tscn")
	(pause.get_node(^"%Menu") as UiMenu).chosen.emit(&"leave")
	await get_tree().process_frame
	eq((get_viewport().gui_get_focus_owner() as UiButton).words, "Cancel", "first answer")
	press(&"ui_accept")
	await get_tree().process_frame
	check(is_instance_valid(pause) and pause.visible, "cancel comes back to the pause menu")
	await _gone(pause)


func test_a_friend_coming_in_ends_the_pause() -> void:
	var pause := (load("res://ui/screens/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	pause.stops_game = true
	add_child(pause)
	Net.player_joined.emit(NetPlayer.make(2, 1, "Friend"))
	check(not get_tree().paused, "the game goes on for both")
	await _gone(pause)


func test_invite_is_only_offered_where_a_friend_can_come_in() -> void:
	var pause := await _opened("res://ui/screens/pause_menu.tscn")
	check((pause.get_node(^"%Menu") as UiMenu).button(&"invite") != null, "alone: it opens the game to friends")
	await _gone(pause)
	Net.state = NetSession.State.CONNECTING
	pause = await _opened("res://ui/screens/pause_menu.tscn")
	check((pause.get_node(^"%Menu") as UiMenu).button(&"invite") == null, "not when nobody can join")
	Net.state = NetSession.State.SOLO
	await _gone(pause)


func test_a_friend_is_asked_once() -> void:
	var invite := await _opened("res://ui/screens/invite_screen.tscn") as InviteScreen
	(invite.get_node(^"%Scroll") as Control).show()
	invite._asked[&"7"] = true
	get_tree().call_group(InviteScreen.GROUP, &"show_friends", {&"7": "Sam", &"8": "Ann"} as Dictionary[StringName, String])
	var friends := invite.get_node(^"%Friends") as UiMenu
	eq([friends.button(&"7").words, friends.button(&"8").words], ["Sam: asked", "Ann"], "who was asked")
	await _gone(invite)


func test_join_shows_friends() -> void:
	var join := await _opened("res://ui/screens/join_screen.tscn") as JoinScreen
	get_tree().call_group(JoinScreen.GROUP, &"show_friends", {&"lobby/1.2": "Sam"} as Dictionary[StringName, String])
	var friends := join.get_node(^"%Friends") as UiMenu
	var picked := [&""]
	friends.chosen.connect(func(id: StringName) -> void: picked[0] = id)
	(friends.get_child(0) as UiButton).pressed.emit()
	eq(picked[0], &"lobby/1.2", "the friend's target")
	await _gone(join)


func test_settings_rows_change_the_real_settings() -> void:
	var action := &"test_whistle"
	var first := InputEventKey.new()
	first.physical_keycode = KEY_F13
	InputMap.add_action(action)
	InputMap.action_add_event(action, first)
	var screen := await _opened("res://ui/screens/settings_screen.tscn")
	var speed: float = Settings.look_speed
	_turn(screen, 1)
	(screen.find_child("LookSpeed") as UiSlider).grab_focus()
	press(&"ui_right")
	near(Settings.look_speed, speed + 0.1, "look speed goes up a step")
	for row: UiKeyRow in (screen.get_node(^"%KeyRows") as Node).get_children():
		if row.key == action:
			row.changed.emit("key:%d" % KEY_F14)
			eq(row.value, "key:%d" % KEY_F14, "the row shows the new key")
	eq(KeyBindings.code_of(action), "key:%d" % KEY_F14, "the action has the new key")
	Settings.reset()
	near((screen.find_child("LookSpeed") as UiSlider).value as float, speed, "a reset shows at once")
	eq(KeyBindings.code_of(action), "key:%d" % KEY_F13, "and the key is back")
	await _gone(screen)
	InputMap.erase_action(action)


func test_a_new_renderer_offers_a_restart_only_where_nothing_is_lost() -> void:
	var friend := NetPlayer.make(2, 1, "Friend")
	Settings.renderer = RendererChoice.Kind.BASIC
	for case: Array in [[&"menu", false, "forward_plus", true], [&"menu", true, "forward_plus", false], [&"road", false, "forward_plus", false],
			[&"menu", false, "mobile", false], [&"menu", false, "gl_compatibility", false]]:
		App.place = case[0]
		if case[1]:
			Net.players[2] = friend
		else:
			Net.players.erase(2)
		var screen := await _opened("res://ui/screens/settings_screen.tscn") as SettingsScreen
		screen.offer_restart(case[2] as String)
		await get_tree().process_frame
		eq(not screen.is_top(), case[3], "asked in %s, a friend here: %s, on %s" % [case[0], case[1], case[2]])
		if not screen.is_top():
			eq((get_viewport().gui_get_focus_owner() as UiButton).words, "Cancel", "first answer")
			press(&"ui_accept")
			await get_tree().process_frame
		eq(Settings.renderer, RendererChoice.Kind.BASIC, "the choice stays")
		await _gone(screen)
	App.place = &"menu"
	Net.players.erase(2)
	Settings.renderer = RendererChoice.Kind.FULL


func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		get_viewport().push_input(event)


func _screens() -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".tscn"):
			found.append(FOLDER.path_join(file))
	check(not found.is_empty(), "there are screens")
	return found


func _opened(path: String) -> UiScreen:
	var screen := (load(path) as PackedScene).instantiate() as UiScreen
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	return screen


func _gone(screen: UiScreen) -> void:
	screen.queue_free()
	await get_tree().process_frame


func _controls(screen: UiScreen) -> Array[Control]:
	var found: Array[Control] = []
	for node: Node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			found.append(control)
	return found


## Cuts what a control is wired to, so trying it doesn't quit the game or change the settings.
func _unplug(from: Node, signal_name: String) -> void:
	for wire: Dictionary in from.get_signal_connection_list(signal_name):
		from.disconnect(signal_name, wire["callable"] as Callable)
