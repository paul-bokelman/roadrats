extends TestSuite
## The kit's parts, the theme and the HUD.


func test_the_saved_themes_match_the_named_values() -> void:
	var made := UiThemeMaker.all()
	for file: String in made:
		_same_theme(file, made[file])


func _same_theme(file: String, made: Theme) -> void:
	var saved := load("res://ui/theme/%s.tres" % file) as Theme
	eq(_sorted(saved.get_type_list()), _sorted(made.get_type_list()), "types")
	for type: String in made.get_type_list():
		eq(saved.get_type_variation_base(type), made.get_type_variation_base(type), "%s's base" % type)
		for kind in Theme.DATA_TYPE_MAX:
			eq(_sorted(saved.get_theme_item_list(kind, type)), _sorted(made.get_theme_item_list(kind, type)), "%s's items" % type)
			for item: String in made.get_theme_item_list(kind, type):
				var want: Variant = made.get_theme_item(kind, item, type)
				var got: Variant = saved.get_theme_item(kind, item, type)
				if want is StyleBoxFlat:
					check(_same_box(got as StyleBoxFlat, want as StyleBoxFlat), "%s/%s is old: run save_theme.gd" % [type, item])
				elif want is PaintBox:
					check(_same_paint(got as PaintBox, want as PaintBox), "%s/%s is old: run save_theme.gd" % [type, item])
				elif not want is Texture2D and not want is StyleBoxEmpty:
					eq(got, want, "%s/%s (run save_theme.gd)" % [type, item])


func test_a_held_direction_repeats() -> void:
	var below := await _menu(1)   # a screen underneath must not repeat too
	var menu := await _menu(20)
	(menu.get_child(0) as Control).grab_focus()
	UiDevice.on_controller = true
	var hold := InputEventJoypadButton.new()
	hold.button_index = JOY_BUTTON_DPAD_DOWN
	hold.pressed = true
	Input.parse_input_event(hold)
	await seconds(UiLook.REPEAT_WAIT * 0.8)
	eq(_place_in(menu), 1, "moves once at first")
	await seconds(UiLook.REPEAT_WAIT * 0.2 + UiLook.REPEAT_EVERY * 3.5)
	var held_at := _place_in(menu)
	check(held_at >= 4 and held_at <= 6, "then repeats: at %d" % held_at)
	hold = hold.duplicate() as InputEventJoypadButton
	hold.pressed = false
	Input.parse_input_event(hold)
	await seconds(UiLook.REPEAT_EVERY * 3.0)
	check(_place_in(menu) <= held_at + 1, "and stops when let go")
	UiDevice.on_controller = false
	_close(menu)
	_close(below)


func test_wasd_moves_like_the_arrows() -> void:
	var menu := await _menu(3)
	(menu.get_child(0) as Control).grab_focus()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_S
	key.pressed = true
	get_viewport().push_input(key)
	eq(_place_in(menu), 1, "S goes down")
	_close(menu)


func test_the_mouse_moves_the_one_highlight() -> void:
	var menu := await _menu(3)
	(menu.get_child(0) as Control).grab_focus()
	(menu.get_child(2) as Control).mouse_entered.emit()
	eq(_place_in(menu), 2, "the hovered button is picked")
	_close(menu)


func test_key_caps_follow_the_device() -> void:
	var cap := (load("res://ui/kit/ui_key.tscn") as PackedScene).instantiate() as UiKey
	cap.action = &"ui_accept"
	add_child(cap)
	var word := cap.get_node(^"%Word") as Label
	UiDevice.note(InputEventKey.new())
	eq(word.text, "Enter", "keyboard")
	UiDevice.note(InputEventJoypadButton.new())
	eq(word.text, "A", "controller")
	UiDevice.note(InputEventKey.new())
	eq(word.text, "Enter", "keyboard again")
	cap.queue_free()


func test_rows_report_only_the_players_changes() -> void:
	var slider := (load("res://ui/kit/ui_slider.tscn") as PackedScene).instantiate() as UiSlider
	add_child(slider)
	var got: Array[Variant] = []
	slider.changed.connect(func(value: Variant) -> void: got.append(value))
	slider.value = 0.5
	eq(got.size(), 0, "setting it is silent")
	(slider.get_node(^"%Slider") as HSlider).value = 0.7
	near(got.back() as float, 0.7, "dragged")
	eq((slider.get_node(^"%Number") as Label).text, "70%", "printed")
	slider.queue_free()


func test_a_toggle_switches() -> void:
	var toggle := (load("res://ui/kit/ui_toggle.tscn") as PackedScene).instantiate() as UiToggle
	add_child(toggle)
	toggle.value = false
	toggle.grab_focus()
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	get_viewport().push_input(event)
	eq(toggle.value, true, "value")
	eq((toggle.get_node(^"%Word") as Label).text, "On", "word")
	toggle.queue_free()


func test_a_key_row_takes_the_next_key() -> void:
	var row := (load("res://ui/kit/ui_key_row.tscn") as PackedScene).instantiate() as UiKeyRow
	add_child(row)
	row.value = "key:%d" % KEY_E
	row.waiting = true
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	get_viewport().push_input(key)
	eq(row.value, "key:%d" % KEY_F, "the new key")
	check(not row.waiting, "done waiting")
	row.waiting = true
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	get_viewport().push_input(pad)
	check(row.waiting and Audio._flat.playing(&"ui_deny") == 1, "a controller button is refused, and heard to be")
	UiDevice.note(InputEventKey.new())
	row.queue_free()


func test_money_reads_well() -> void:
	eq(UiText.money(0), "$0", "nothing")
	eq(UiText.money(950), "$950", "hundreds")
	eq(UiText.money(1234567), "$1,234,567", "millions")
	eq(UiText.money(-1200), "-$1,200", "a debt")


func test_the_hud_is_empty_until_told_something() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var parts: Array[String] = ["%Prompt", "%Carry", "%Crew", "%Notice", "%Countdown"]
	for part: String in parts:
		check(not (hud.get_node(part) as Control).visible, "%s starts hidden" % part)
	hud.show_prompt([UiKeyLine.make("Open", &"ui_accept")])
	hud.show_carried("Television", 1200)
	hud.say("Hello")
	hud.show_countdown(3, "Leaving")
	hud.set_member(2, "Sam")
	hud.set_talking(2, true)
	for part: String in parts:
		check((hud.get_node(part) as Control).visible, "%s shows" % part)
	hud.hide_prompt()
	hud.hide_carried()
	hud.hide_countdown()
	hud.remove_member(2)
	await seconds(UiLook.NOTICE_TIME + UiLook.FADE * 2.0)
	for part: String in parts:
		check(not (hud.get_node(part) as Control).visible, "%s is gone again" % part)
	hud.queue_free()


func test_the_cash_shows_only_when_it_changes_and_no_meter_ever() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var trip := hud.get_node(^"%Trip") as Control
	check(not trip.visible, "nothing at first")
	hud.show_trip(0.9, 0.2, false, 40, "Next: the diner", 1200.0)
	check(trip.visible and (trip.get_node(^"%Cash") as Label).text == "$40", "the wad, once")
	eq(trip.find_children("*", "Control", true, false).size(), 1, "and nothing else: no gas, no heat, no way")
	await seconds(HudTrip.STAYS + UiLook.FADE * 2.0)
	check(not trip.visible, "then it is gone")
	hud.show_trip(0.1, 0.9, true, 40, "Next: the diner", 300.0)
	check(not trip.visible, "an empty tank shows nothing here: the dash does")
	hud.show_trip(0.1, 0.9, true, 65, "Next: the diner", 300.0)
	check(trip.visible and (trip.get_node(^"%Cash") as Label).text == "$65", "more money shows again")
	hud.queue_free()


func test_the_pause_is_the_map_with_a_cross_where_the_truck_is() -> void:
	var before := App.run
	var route := RunRoute.new([RunRoute.Place.stop(&"start", "Little Hope", 0.0), RunRoute.Place.stop(&"gas", "Mostly Fixed", 4000.0), RunRoute.Place.stop(&"buyer", "The buyer", 8000.0)])
	App.run = Run.start(route, ["a"], 7, RunTuning.standard())
	App.run.truck.metres = 2000.0
	var pause := (load("res://ui/screens/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	add_child(pause)
	var map := pause.get_node(^"%Map") as UiRoute
	eq(map.marks.size(), 3, "every stop is on it")
	check(is_equal_approx(map.here, 0.25) and map.marks.has(0.5), "the cross is a quarter of the way, the middle stop half way")
	pause.queue_free()
	App.run = before
	var alone := (load("res://ui/screens/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	add_child(alone)
	check((alone.get_node(^"%Map") as UiRoute).here < 0.0, "outside a run the map is only a road")
	alone.queue_free()


func test_he_is_taught_three_things_once_and_never_again() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var before := Hud._taught.duplicate()
	Hud._taught.clear()
	check(hud.teach(&"get_in", "get in", &"use"), "the first time he is told")
	check((hud.get_node(^"%Notice/%Key") as UiKey).visible and (hud.get_node(^"%Notice") as Control).visible, "on tape, with its key")
	check(not hud.teach(&"get_in", "get in", &"use"), "never twice")
	check(hud.teach(&"ropes", "the ropes are working loose: stop and tighten") and hud.teach(&"dry", "nearly dry: the spare can is on the bed"), "three things")
	check(not (hud.get_node(^"%Notice/%Key") as UiKey).visible, "a tape without a key has none")
	check(not hud.teach(&"more", "and another thing"), "and no fourth")
	Hud._taught = before
	hud.queue_free()


func test_a_prompt_is_never_more_than_three_lines() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var four: Array[UiKeyLine] = [UiKeyLine.make("Take", &"use"), UiKeyLine.make("Shove", &"punch"), UiKeyLine.make("Throw", &"throw"), UiKeyLine.make("Open", &"ui_accept")]
	hud.show_prompt(four)
	var keys := hud.get_node(^"%Prompt/%Keys") as UiKeyList
	eq(keys.lines.size(), HudPrompt.MOST, "three verbs at most")
	hud.name_thing(null, "Gas can")
	eq(keys.lines.size(), HudPrompt.MOST - 1, "and its name is one of the three")
	hud.queue_free()


func test_the_crosshair_says_it_by_its_shape() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var crosshair := hud.get_node(^"%Crosshair") as UiCrosshair
	eq(crosshair.aim, UiCrosshair.Aim.DOT, "a dot when there is nothing")
	hud.show_prompt([UiKeyLine.make("Open", &"ui_accept")])
	eq(crosshair.aim, UiCrosshair.Aim.RING, "a ring when there is something to use")
	hud.set_aim(UiCrosshair.Aim.HAND)
	eq(crosshair.aim, UiCrosshair.Aim.HAND, "a hand when the game says a rail is in reach, whatever the prompt")
	hud.hide_prompt()
	hud.set_aim(UiCrosshair.Aim.DOT)
	eq(crosshair.aim, UiCrosshair.Aim.DOT, "and a dot again")
	hud.queue_free()


func test_a_long_name_on_a_tape_is_cut_and_shows_it() -> void:
	eq(UiText.short("Sam"), "Sam", "a short one is left alone")
	eq(UiText.short("Bartholomew the Third"), "Bartholomew the…", "a long one is cut after %d letters" % UiText.NAME)
	eq(UiText.short("Wolfeschlegelste"), "Wolfeschlegelste", "one that just fits is whole")


func test_the_big_moment_is_lettered_and_goes_by_itself() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	var title := hud.get_node(^"%Title") as HudTitle
	check(not title.visible, "nothing at first")
	hud.show_title("Night", "the buyer has left")
	var big := title.get_node(^"%Big") as Label
	check(title.visible and big.visible_characters == 0, "it begins with no letter")
	await seconds(HudTitle.A_LETTER * 5.0 + HudTitle.UNDER_AFTER + HudTitle.UNDER_TAKES + 0.2)
	check(big.visible_characters == 5 and is_equal_approx((title.get_node(^"%Under") as Label).visible_ratio, 1.0), "then all of it is there")
	await seconds(HudTitle.STAYS + UiLook.FADE * 2.0)
	check(not title.visible, "and it goes by itself")
	hud.queue_free()


func test_a_friend_is_listed_only_while_he_talks_or_is_in_trouble() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	hud.set_member(2, "Sam")
	var line := hud.get_node(^"%Crew").get_node(^"%Members").get_child(0) as Control
	check(not line.visible, "quiet and fine: not there")
	hud.set_talking(2, true)
	check(line.visible, "talking: his name")
	hud.set_talking(2, false)
	check(not line.visible, "and gone again")
	hud.set_member(2, "Sam", "Left behind")
	check(line.visible, "in trouble: there until he isn't")
	hud.queue_free()


func test_what_he_can_do_with_what_he_holds() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child(hud)
	hud.show_held([UiKeyLine.make("Honk", &"punch"), UiKeyLine.make("Drop", &"throw"), UiKeyLine.make("Throw", &"throw", true)])
	var list := hud.get_node(^"%Carry").get_node(^"%Keys") as UiKeyList
	await get_tree().process_frame
	await get_tree().process_frame
	eq(list.get_child_count(), 3, "a line each")
	check(list.get_child(0).get_rect().end.y <= list.get_child(1).get_rect().position.y, "under each other")
	var keys := list.find_children("*", "UiKey", true, false)
	check((keys[0].get_node(^"%Mouse") as Control).visible and not (keys[1].get_node(^"%Mouse") as Control).visible, "a mouse button is a mouse, a key its letter")
	var first := list.get_child(0)
	hud.show_held([UiKeyLine.make("Honk", &"punch"), UiKeyLine.make("Drop", &"throw"), UiKeyLine.make("Throw", &"throw", true)])
	check(list.get_child(0) == first, "saying it again builds nothing")
	hud.show_held([])
	check(not (hud.get_node(^"%Carry") as Control).visible, "empty hands")
	hud.queue_free()


func test_the_prompt_stands_beside_what_he_looks_at() -> void:
	var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	var camera := Camera3D.new()
	var thing := Node3D.new()
	thing.position = Vector3(0.0, 0.0, -2.0)
	for node: Node in [camera, thing, hud]:
		add_child(node)
	camera.make_current()
	var prompt := hud.get_node(^"%Prompt") as HudPrompt
	hud.show_prompt([UiKeyLine.make("Pick up", &"use")])
	var under := prompt.position
	hud.name_thing(thing, "Vase", 80)
	hud.show_prompt([UiKeyLine.make("Pick up", &"use")])
	check((prompt.get_node(^"%Thing") as Control).visible, "its name shows")
	check(prompt.position.y < under.y and prompt.position.x > get_viewport().get_visible_rect().size.x * 0.5, "beside it, clear of the crosshair")
	thing.position.x = 50.0
	prompt._place()
	check(get_viewport().get_visible_rect().encloses(prompt.get_rect()), "never off the screen")
	thing.free()
	await get_tree().process_frame
	await get_tree().process_frame
	eq(prompt.position, prompt._spot(), "it is gone: back under the middle")
	check(not (prompt.get_node(^"%Thing") as Control).visible, "and says no name")
	for node: Node in [camera, hud]:
		node.queue_free()


func _menu(count: int) -> UiMenu:
	var screen := (load("res://ui/kit/ui_screen.tscn") as PackedScene).instantiate() as UiScreen
	add_child(screen)
	var menu := (load("res://ui/kit/ui_menu.tscn") as PackedScene).instantiate() as UiMenu
	var items: Dictionary[StringName, String] = {}
	for i in count:
		items[StringName("item%d" % i)] = "Item %d" % i
	menu.items = items
	screen.content.add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	return menu


func _close(menu: UiMenu) -> void:
	for screen: UiScreen in find_children("*", "UiScreen", false, false):
		if screen.is_ancestor_of(menu):
			screen.queue_free()


func _place_in(menu: UiMenu) -> int:
	return get_viewport().gui_get_focus_owner().get_index() if menu else -1


func _same_box(a: StyleBoxFlat, b: StyleBoxFlat) -> bool:
	return a != null and a.bg_color.is_equal_approx(b.bg_color) and a.border_color.is_equal_approx(b.border_color) \
		and a.draw_center == b.draw_center and a.border_width_left == b.border_width_left \
		and a.corner_radius_top_left == b.corner_radius_top_left \
		and a.content_margin_left == b.content_margin_left and a.content_margin_top == b.content_margin_top


func _same_paint(a: PaintBox, b: PaintBox) -> bool:
	return a != null and a.kind == b.kind and a.fill.is_equal_approx(b.fill) and a.under.is_equal_approx(b.under) and a.mark.is_equal_approx(b.mark) \
		and a.edge.is_equal_approx(b.edge) and a.tape.is_equal_approx(b.tape) and is_equal_approx(a.creases, b.creases) \
		and [a.wonk, a.corner, a.thick, a.content_margin_left, a.content_margin_top, a.content_margin_bottom] == [b.wonk, b.corner, b.thick, b.content_margin_left, b.content_margin_top, b.content_margin_bottom]


func _sorted(names: PackedStringArray) -> PackedStringArray:
	names.sort()
	return names
