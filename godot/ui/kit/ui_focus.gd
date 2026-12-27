class_name UiFocus
extends RefCounted
## One highlight, whatever the device: the control under the mouse is also the one the keys are on.


static func wire(control: Control) -> void:
	control.mouse_entered.connect(_hovered.bind(control))
	control.focus_entered.connect(Audio.play.bind(&"ui_hover"))


static func _hovered(control: Control) -> void:
	var typing := control.get_viewport().gui_get_focus_owner() as LineEdit
	if control.focus_mode == Control.FOCUS_ALL and not (typing and typing.is_editing()):
		control.grab_focus()


## The first control inside `root` that keys can land on.
static func first_in(root: Node) -> Control:
	for child: Node in root.get_children():
		var control := child as Control
		if control and not control.is_visible_in_tree():
			continue
		if control and control.focus_mode == Control.FOCUS_ALL:
			return control
		var inside := first_in(child)
		if inside:
			return inside
	return null
