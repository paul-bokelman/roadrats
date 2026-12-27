class_name UiTextField
extends LineEdit
## A line to type in. Enter gives `text_submitted`; up and down leave it.


func _ready() -> void:
	custom_minimum_size.y = UiLook.CONTROL_HEIGHT
	UiFocus.wire(self)


func _gui_input(event: InputEvent) -> void:
	if is_editing() and (event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down")):
		unedit()   # and the press carries on to the next control
