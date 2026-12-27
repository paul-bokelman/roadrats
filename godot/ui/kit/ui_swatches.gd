class_name UiSwatches
extends UiRow
## One of a few colours, all of them seen at once. `value` is the colour's number, from 0. What is `taken` is crossed out and
## stepped over.

@export var colours: PackedColorArray = []

var taken: PackedInt32Array = []:
	set(value_):
		taken = value_
		if is_node_ready():
			_strip.queue_redraw()

const REST := 0.7                     ## of its room, a dab of colour
const LIT := 0.9                       ## the one that is chosen
const EDGE := 3.0

@onready var _strip: Control = %Strip


func _ready() -> void:
	super()
	_strip.custom_minimum_size.y = UiLook.DOT * 3.0
	_strip.draw.connect(_paint)
	_strip.gui_input.connect(_strip_input)


func hints() -> Dictionary[StringName, String]:
	return {&"ui_left": "Previous", &"ui_right": "Next"}


func _show_value() -> void:
	_strip.queue_redraw()


func _step(way: int) -> void:
	var next := value as int
	for i in colours.size():
		next = wrapi(next + way, 0, colours.size())
		if next not in taken:
			break
	Audio.play(&"ui_click")
	_change(next)


func _use() -> void:
	_step(1)


func _strip_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		grab_focus()
		var which := clampi(int(click.position.x / _strip.size.x * colours.size()), 0, colours.size() - 1)
		if which not in taken and which != value:
			Audio.play(&"ui_click")
			_change(which)


func _paint() -> void:
	var room := _strip.size.x / maxi(colours.size(), 1)
	var most := minf(room, _strip.size.y)
	var look := UiLook.STYLE
	for i in colours.size():
		var middle := Vector2(room * (i + 0.5), _strip.size.y * 0.5)
		if i == value:
			_dab(middle, most * LIT + EDGE * 2.0, look.text, i)
		_dab(middle, most * (LIT if i == value else REST), colours[i], i)
		if i in taken:
			var arm := Vector2.ONE * most * REST * 0.5
			for stroke: Vector2 in [arm, Vector2(arm.x, -arm.y)]:
				_strip.draw_line(middle - stroke, middle + stroke, look.under, EDGE + 1.0, true)


func _dab(middle: Vector2, wide: float, colour: Color, number: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number + 1
	var shape := PaintBox.outline(Vector2.ONE * wide, PaintBox.Kind.CUT, 2.0, 0.0, wide * 0.3, dice)
	_strip.draw_colored_polygon(Transform2D(0.0, middle - Vector2.ONE * wide * 0.5) * shape, colour)
