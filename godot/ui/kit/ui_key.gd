class_name UiKey
extends PanelContainer
## The key or controller button for an action, drawn as a cap; a mouse button as a little mouse. Follows the device in use and the player's own keys.

@export var action: StringName:
	set(value):
		action = value
		if is_node_ready():
			refresh()


func _ready() -> void:
	add_to_group(UiDevice.KEY_LABELS)
	UiDevice.watch(get_tree())
	refresh()


func refresh() -> void:
	(%Word as Label).text = UiDevice.name_of(action)
	var button := UiDevice.mouse_button_of(action)
	(%Word as Label).visible = button == MOUSE_BUTTON_NONE
	(%Mouse as UiMouse).visible = button != MOUSE_BUTTON_NONE
	(%Mouse as UiMouse).button = button
	theme_type_variation = &"KeyCap" if button == MOUSE_BUTTON_NONE else &"KeyMouse"
