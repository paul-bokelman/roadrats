class_name UiToggle
extends UiRow
## On or off. `value` is a bool.

@onready var _word: Label = %Word


func hints() -> Dictionary[StringName, String]:
	return {&"ui_accept": "Switch"}


func _show_value() -> void:
	_word.text = "On" if (value as bool) else "Off"


func _step(_way: int) -> void:
	_use()


func _use() -> void:
	Audio.play(&"ui_click")
	_change(not (value as bool))
