extends TripSuite
## A run with a controller in the hands: every button a run needs is on it, does its work, and is what the screen shows.

const NEEDED: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back", &"look_left", &"look_right", &"look_up",
		&"look_down", &"jump", &"run", &"crouch", &"use", &"punch", &"reach", &"throw", &"pause"]


func test_every_action_is_on_the_pad_and_no_two_on_one_button() -> void:
	var taken: Dictionary[String, StringName] = {}
	for action: StringName in NEEDED:
		var event := _on_pad(action)
		check(event != null, "%s has a button" % action)
		if event == null:
			continue
		var button := "b%d" % (event as InputEventJoypadButton).button_index if event is InputEventJoypadButton \
				else "a%d%s" % [(event as InputEventJoypadMotion).axis, "+" if (event as InputEventJoypadMotion).axis_value > 0.0 else "-"]
		check(not taken.has(button), "%s has a button of its own, not that of %s" % [action, taken.get(button)])
		taken[button] = action


func test_the_buttons_do_their_work_and_are_shown() -> void:
	me.local.input.script_intent = null
	_press(&"use")
	check(UiDevice.on_controller, "the pad is in use")
	for button: StringName in [&"use", &"jump", &"reach", &"crouch", &"run", &"punch", &"throw"]:
		_press(button, false)
		await steps(2)
		_press(button)
		var done := false
		for i in 4:
			await steps(1)
			var does := me.local.intent
			done = done or {&"use": does.use, &"jump": does.jump_held, &"reach": does.reach_held, &"crouch": does.crouch, &"run": does.run,
					&"punch": does.punch_held, &"throw": does.throw_held}[button] as bool
		check(done, "%s works" % button)
		_press(button, false)
		await steps(2)
	var yaw := me.yaw
	_press(&"look_right")
	await seconds(0.3)
	_press(&"look_right", false)
	check(me.yaw < yaw - 0.1, "he looks to the right: %.2f" % (yaw - me.yaw))


func test_he_drives_with_it_and_pauses() -> void:
	(place.truck.seats._seats[0] as Seat).door.use(me)
	await steps(4)
	me.local.input.script_intent = null
	_press(&"move_forward")
	await seconds(1.5)
	check(place.truck.forward_speed() > 2.0, "the stick is the pedal: %.1f" % place.truck.forward_speed())
	var shown := _caps(place.hud.hud._carry)
	check("LS" in shown and "A" in shown and "X" in shown and "W" not in shown, "the corner shows the pad's buttons: %s" % [shown])
	_press(&"move_forward", false)
	_press(&"use")
	await steps(3)
	_press(&"use", false)
	check(me.seat == null, "out again")
	await steps(3)
	_press(&"pause")
	await steps(2)
	_press(&"pause", false)
	check(UiScreen.any_open(), "the pause menu")
	await get_tree().process_frame
	_tap(JOY_BUTTON_DPAD_DOWN)
	await get_tree().process_frame
	var on := get_viewport().gui_get_focus_owner() as UiButton
	eq(on.words if on != null else "", "Invite", "one down from Resume")
	_tap(JOY_BUTTON_B)
	await get_tree().create_timer(0.5, true).timeout
	check(not UiScreen.any_open() and not get_tree().paused, "B closes it")


func _on_pad(action: StringName) -> InputEvent:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			return event
	return null


func _press(action: StringName, down := true) -> void:
	var event := _on_pad(action).duplicate() as InputEvent
	event.device = 0
	if event is InputEventJoypadButton:
		(event as InputEventJoypadButton).pressed = down
		(event as InputEventJoypadButton).pressure = 1.0 if down else 0.0
	elif not down:
		(event as InputEventJoypadMotion).axis_value = 0.0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _caps(under: Node) -> Array[String]:
	var out: Array[String] = []
	for cap: Node in under.find_children("*", "UiKey", true, false):
		out.append((cap.get_node(^"%Word") as Label).text)
	return out
