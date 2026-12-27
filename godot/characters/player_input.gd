class_name PlayerInput
extends Node
## Controls -> PlayerIntent. The only place that reads the keyboard, mouse and controller for the player: whatever else
## needs a button of his asks LocalPlayer.intent. Quiet while a screen is open.

var script_intent: PlayerIntent = null  ## tests and demos: do this instead of the controls

var _mouse := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if script_intent != null or UiScreen.any_open():
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += motion.relative


## How far he turned since the last picture: radians to the right and down.
func take_look(tuning: PlayerTuning, delta: float) -> Vector2:
	var mouse := _mouse
	_mouse = Vector2.ZERO
	if script_intent != null or UiScreen.any_open():
		return Vector2.ZERO
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	return (mouse * tuning.mouse_speed + stick * tuning.stick_speed * delta) * Settings.look_speed


func read() -> PlayerIntent:
	var intent := PlayerIntent.new()
	if script_intent != null:
		return _read_script()
	if UiScreen.any_open():
		return intent
	intent.move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	intent.run = Input.is_action_pressed(&"run")
	intent.crouch = Input.is_action_pressed(&"crouch")
	intent.jump_held = Input.is_action_pressed(&"jump")
	intent.jump = Input.is_action_just_pressed(&"jump")
	intent.use = Input.is_action_just_pressed(&"use")
	intent.reach_held = Input.is_action_pressed(&"reach")
	intent.steal = intent.use and intent.reach_held
	intent.pause = Input.is_action_just_pressed(&"pause")
	return intent


func _read_script() -> PlayerIntent:
	var now := PlayerIntent.new()
	now.move = script_intent.move
	now.look = script_intent.look
	now.run = script_intent.run
	now.crouch = script_intent.crouch
	now.jump = script_intent.jump
	now.jump_held = script_intent.jump_held
	now.use = script_intent.use
	now.reach_held = script_intent.reach_held
	now.steal = script_intent.steal or (now.use and now.reach_held)
	now.pause = script_intent.pause
	now.pace = script_intent.pace
	script_intent.spend()
	return now
