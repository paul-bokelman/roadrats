class_name UiTabs
extends HBoxContainer
## Pages of a long list, one button each. Q and E, or the shoulder buttons, turn them from anywhere on the screen.

signal turned(page: int)

const BUTTON := preload("res://ui/kit/ui_button.tscn")
const TURN: Array[StringName] = [&"ui_page_up", &"ui_page_down"]

var page := 0
var _group := ButtonGroup.new()


func set_pages(titles: PackedStringArray) -> void:
	theme_type_variation = &"WideLine"
	for i in titles.size():
		var tab := BUTTON.instantiate() as UiButton
		tab.text = titles[i]
		tab.toggle_mode = true
		tab.button_group = _group
		tab.focus_mode = Control.FOCUS_NONE
		tab.theme_type_variation = &"Tab"
		tab.pressed.connect(turn_to.bind(i))
		add_child(tab)
		tab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING       # (as wide as its word)
		UiLively.askew(tab, [-2.0, 1.2, -0.8][i % 3])
	UiDevice.watch_pages()
	turn_to(0)


func turn_to(to: int) -> void:
	page = posmod(to, get_child_count())
	(get_child(page) as UiButton).button_pressed = true
	turned.emit(page)


func _unhandled_input(event: InputEvent) -> void:
	for i in 2:
		if is_visible_in_tree() and event.is_action_pressed(TURN[i]):
			get_viewport().set_input_as_handled()
			Audio.play(&"ui_move")
			turn_to(page + (1 if i else -1))
