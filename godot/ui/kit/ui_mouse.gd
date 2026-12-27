class_name UiMouse
extends Control
## A little mouse with the button to press filled in. Part of a UiKey.

const SIZE := Vector2(22.0, 28.0)
const EDGE := 2.0

var button := MOUSE_BUTTON_LEFT:
	set(value):
		button = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = SIZE + Vector2.ONE * EDGE * 2.0
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var look := UiLook.STYLE
	var body := Rect2(Vector2.ONE * EDGE, SIZE)
	var round_ := int(SIZE.x * 0.5)
	_box(body.grow(EDGE), look.under, [round_ + 2, round_ + 2, round_ + 2, round_ + 2])
	_box(body, look.text, [round_, round_, round_, round_])
	var half := Vector2(SIZE.x * 0.5, SIZE.y * 0.46)
	if button == MOUSE_BUTTON_MIDDLE:
		_box(Rect2(body.position + Vector2(SIZE.x * 0.5 - 3.0, 4.0), Vector2(6.0, half.y)), look.accent_text, [3, 3, 3, 3])
		return
	var right := button == MOUSE_BUTTON_RIGHT
	var at := body.position + (Vector2(half.x + 1.0, 0.0) if right else Vector2.ZERO)
	_box(Rect2(at, half - Vector2(1.0, 0.0)), look.accent_text, [2, round_, 3, 2] if right else [round_, 2, 2, 3])
	if right:
		_box(Rect2(at + Vector2(1.0, 2.0), half - Vector2(4.0, 5.0)), look.accent, [1, round_ - 2, 2, 1])
	else:
		_box(Rect2(at + Vector2(2.0, 2.0), half - Vector2(4.0, 5.0)), look.accent, [round_ - 2, 1, 1, 2])


## corners: how round, clockwise from the top left.
func _box(rect: Rect2, colour: Color, corners: Array) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.corner_radius_top_left = corners[0]
	box.corner_radius_top_right = corners[1]
	box.corner_radius_bottom_right = corners[2]
	box.corner_radius_bottom_left = corners[3]
	draw_style_box(box, rect)
