class_name UiKeyRow
extends UiRow
## The key for one action. Use it, then press the new key; Esc or B leaves it as it was, another controller button is refused. `value` is a KeyBindings code.

var waiting := false:
	set(value_):
		waiting = value_
		set_process_input(waiting)
		_show_value()

@onready var _word: Label = %Word


func _ready() -> void:
	super()
	set_process_input(false)
	focus_exited.connect(_stop)
	hidden.connect(_stop)


func hints() -> Dictionary[StringName, String]:
	return {&"ui_accept": "Change"}


func _show_value() -> void:
	_word.text = "Press a key" if waiting else KeyBindings.name_of(value as String)


func _use() -> void:
	Audio.play(&"ui_select")
	waiting = true


func _stop() -> void:
	if waiting:
		waiting = false


## While waiting, every press is for this row and nothing else.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed():
		return
	if event.is_action_pressed(&"ui_cancel"):
		waiting = false
	elif KeyBindings.code_from(event) != "":
		waiting = false
		_change(KeyBindings.code_from(event))
	else:
		Audio.play(&"ui_deny")
