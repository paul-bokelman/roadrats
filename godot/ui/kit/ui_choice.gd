class_name UiChoice
extends UiRow
## One of a few options, stepped through in a circle. `value` is the option's number, from 0.

@export var options: PackedStringArray = []

@onready var _word: Label = %Word


func _ready() -> void:
	super()
	(%Previous as Label).gui_input.connect(_arrow_input.bind(-1))
	(%Next as Label).gui_input.connect(_arrow_input.bind(1))


func hints() -> Dictionary[StringName, String]:
	return {&"ui_left": "Previous", &"ui_right": "Next"}


func _show_value() -> void:
	_word.text = options[value as int]


func _step(way: int) -> void:
	Audio.play(&"ui_click")
	_change(wrapi((value as int) + way, 0, options.size()))


func _use() -> void:
	_step(1)


func _arrow_input(event: InputEvent, way: int) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_step(way)
