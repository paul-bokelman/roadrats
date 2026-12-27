class_name UiRow
extends PanelContainer
## One line of a settings list: a name on the left, a value on the right. The base of UiSlider, UiToggle, UiChoice and UiKeyRow.
## Set `value` to show it; `changed` comes only from the player.

signal changed(value: Variant)

@export var text := "":
	set(value_):
		text = value_
		if is_node_ready():
			_name.text = text
@export var key: StringName   ## which value this row is for; the screen that owns it decides what that means

var value: Variant:
	set(value_):
		value = value_
		if is_node_ready():
			_show_value()

@onready var _name: Label = %Name


func _ready() -> void:
	custom_minimum_size.y = UiLook.CONTROL_HEIGHT
	(%Value as Control).custom_minimum_size.x = UiLook.VALUE_WIDTH
	_name.text = text
	UiFocus.wire(self)
	focus_entered.connect(func() -> void: theme_type_variation = &"RowLit")
	focus_exited.connect(func() -> void: theme_type_variation = &"Row")
	if value != null:
		_show_value()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"ui_left", true):
		accept_event()
		_step(-1)
	elif event.is_action_pressed(&"ui_right", true):
		accept_event()
		_step(1)
	elif event.is_action_pressed(&"ui_accept") or (click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		accept_event()
		_use()


## What the keys do on this row, for the hints: {action: words}.
func hints() -> Dictionary[StringName, String]:
	return {}


func _show_value() -> void:
	pass


## Left (-1) or right (1).
func _step(_way: int) -> void:
	pass


## Enter, A or a click.
func _use() -> void:
	pass


func _change(to: Variant) -> void:
	if to != value:
		value = to
		changed.emit(to)
