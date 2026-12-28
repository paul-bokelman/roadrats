class_name UiLively
extends RefCounted
## How parts move, which is like paper: a sheet is slapped on askew, the choice you land on lifts and leans, a press
## squashes it, and a screen's lines arrive one after the other. How much and how fast is the style's (UiStyle). It never moves the layout or where a click counts.

const PRESS := 0.94
const WIDE := 260.0                 ## a part this wide grows as the look says; a wider one less, so that all feel alike
const RISE := 26.0                  ## pixels a part comes from


static func wire(control: Control) -> void:
	control.focus_entered.connect(_land.bind(control, true))
	control.focus_exited.connect(_land.bind(control, false))
	var button := control as BaseButton
	if button != null:
		button.button_down.connect(_press.bind(control))
		button.button_up.connect(_land.bind(control, true))


## The parts of a screen come in, top to bottom.
static func arrive(parts: Array[Control]) -> void:
	var look := UiLook.STYLE
	for i in parts.size():
		var part := parts[i]
		_ready_to_move(part)
		part.modulate.a = 0.0
		part.offset_transform_position = Vector2(0.0, RISE)
		var tween := part.create_tween().set_parallel()
		tween.tween_property(part, ^"modulate:a", 1.0, look.enter_seconds * 0.5).set_delay(i * look.stagger)
		tween.tween_property(part, ^"offset_transform_position", Vector2.ZERO, look.enter_seconds) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * look.stagger)


## It lies a little crooked from now on. turns: times the style's angle; its sign is the way.
static func askew(control: Control, turns: float) -> void:
	_ready_to_move(control)
	control.set_meta(&"askew", deg_to_rad(UiLook.STYLE.crooked * turns))
	control.offset_transform_rotation = control.get_meta(&"askew") as float


## Paper put down by hand: it comes from a little above, turned, and settles where it lies.
static func slap(control: Control) -> void:
	var look := UiLook.STYLE
	var rest := control.get_meta(&"askew", 0.0) as float
	var tween := _fresh(control).set_parallel()
	control.offset_transform_scale = Vector2.ONE * 1.12
	control.offset_transform_rotation = rest + deg_to_rad(look.flop) * (1.0 if rest <= 0.0 else -1.0)
	tween.tween_property(control, ^"offset_transform_scale", Vector2.ONE, look.enter_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"offset_transform_rotation", rest, look.enter_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Banged on with a rubber stamp: there at once, too big, askew.
static func stamp(control: Control, turns := -4.0) -> void:
	askew(control, turns)
	control.modulate.a = 1.0
	control.offset_transform_scale = Vector2.ONE * 1.9
	_fresh(control).tween_property(control, ^"offset_transform_scale", Vector2.ONE, UiLook.STYLE.react_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Unseen, in its place, until it arrives.
static func hold_back(parts: Array[Control]) -> void:
	for part: Control in parts:
		part.modulate.a = 0.0


static func _land(control: Control, on: bool) -> void:
	var look := UiLook.STYLE
	if not control.is_inside_tree():
		return
	if _in_a_list(control):
		return
	var much := minf(WIDE / maxf(control.size.x, 1.0), 1.0)
	var tween := _fresh(control)
	var big := Vector2.ONE * (1.0 + look.grow * much) if on else Vector2.ONE
	tween.tween_property(control, ^"offset_transform_scale", big, look.react_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if on:
		var lean := deg_to_rad(look.tilt) * much * (1.0 if control.get_index() % 2 else -1.0)
		tween.parallel().tween_property(control, ^"offset_transform_rotation", lean, look.react_seconds)
	else:
		tween.parallel().tween_property(control, ^"offset_transform_rotation", 0.0, look.react_seconds)


static func _press(control: Control) -> void:
	_fresh(control).tween_property(control, ^"offset_transform_scale", Vector2.ONE * PRESS, UiLook.STYLE.react_seconds * 0.4)


## A list that scrolls cuts off what grows past its edge.
static func _in_a_list(control: Control) -> bool:
	var above := control.get_parent()
	while above is Container:
		if above is ScrollContainer:
			return true
		above = above.get_parent()
	return false


static func _ready_to_move(control: Control) -> void:
	control.offset_transform_enabled = true
	control.offset_transform_visual_only = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 0.5)


static func _fresh(control: Control) -> Tween:
	_ready_to_move(control)
	var old := control.get_meta(&"lively") as Tween if control.has_meta(&"lively") else null
	if old != null:
		old.kill()
	var tween := control.create_tween()
	control.set_meta(&"lively", tween)
	return tween
