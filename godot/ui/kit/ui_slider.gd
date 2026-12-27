class_name UiSlider
extends UiRow
## A number between two ends. `value` is a float.

@export var lowest := 0.0
@export var highest := 1.0
@export var step := 0.05
@export var shown_times := 100.0   ## the number printed is value x this
@export var unit := "%"

@onready var _slider: HSlider = %Slider
@onready var _number: Label = %Number


func _ready() -> void:
	_slider.min_value = lowest
	_slider.max_value = highest
	_slider.step = step
	_number.custom_minimum_size.x = UiLook.NUMBER_WIDTH
	super()
	_slider.value_changed.connect(_change)


func hints() -> Dictionary[StringName, String]:
	return {&"ui_left": "Less", &"ui_right": "More"}


func _show_value() -> void:
	_slider.set_value_no_signal(value as float)
	_number.text = "%d%s" % [roundi((value as float) * shown_times), unit]


func _step(way: int) -> void:
	_change(clampf(snappedf((value as float) + way * step, step), lowest, highest))
