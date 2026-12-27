class_name UiCrosshair
extends Control
## A dot where he aims, always there. Left of it, while he winds up, one stroke of paint that starts thin at its foot and gets
## fatter: how far he has got. All the way, it changes colour and gives a little jump; let go, and it is gone at once, softly.

const STEPS := 22
const ROUND := 7                        ## points in a rounded end
const EDGE := 3.0                       ## pixels of dark round it
const LEAST := 0.04                     ## less isn't drawn
const JUMP := 0.16                      ## how much bigger, all the way
const RAGGED: Array[float] = [0.0, 0.055, 0.015, 0.075, 0.02, 0.045]     ## radians the hairs at its head stick out

@export_range(0.0, 1.0) var value := 0.0:
	set(much):
		if much != value:
			var before := value
			value = much
			_change(before, much)

var _painted := 0.0                     ## what is drawn: stays while it fades
var _there := 0.0                       ## how much of it can be seen
var _jump := 0.0
var _tween: Tween


func _draw() -> void:
	if _there > 0.0 and _painted > LEAST:
		var look := UiLook.STYLE
		var full := _painted >= 1.0
		_stroke(1.0, EDGE, Color(look.under, 0.9 * _there), false)
		_stroke(_painted, 0.0, Color(look.warning if full else look.accent, _there), not full)
	draw_circle(Vector2.ZERO, UiLook.DOT_RADIUS + UiLook.DOT_EDGE, UiLook.STYLE.shade, true, -1.0, true)
	draw_circle(Vector2.ZERO, UiLook.DOT_RADIUS, UiLook.STYLE.text, true, -1.0, true)


func _change(before: float, much: float) -> void:
	if much > 0.0:
		_painted = much
	if before == 0.0:
		_jump = 0.0
	if (much > 0.0) != (before > 0.0):
		_move(^"_there", 1.0 if much > 0.0 else 0.0)
	if much >= 1.0:
		_jump = JUMP
		_move(^"_jump", 0.0)
	queue_redraw()


func _move(what: NodePath, to: float) -> void:
	if not is_inside_tree():
		set(what.get_concatenated_names(), to)
		return
	if _tween != null:
		_tween.kill()
	if what != ^"_there":
		_there = 1.0
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, what, to, UiLook.FADE)
	_tween.parallel().tween_method(func(_at: float) -> void: queue_redraw(), 0.0, 1.0, UiLook.FADE)


## From its foot, much of the way. grown: pixels bigger all round. ragged: its head is where the brush is now.
func _stroke(much: float, grown: float, colour: Color, ragged: bool) -> void:
	var outside := PackedVector2Array()
	var inside := PackedVector2Array()
	var foot := PI - UiLook.POWER_SPAN * 0.5
	var head := PI - UiLook.POWER_SPAN * 0.5 + UiLook.POWER_SPAN * much
	for i in STEPS + 1:
		var angle := lerpf(foot, head, float(i) / STEPS)
		var way := Vector2(cos(angle), sin(angle))
		var along := clampf((angle - foot) / UiLook.POWER_SPAN, 0.0, 1.0)
		var half := lerpf(UiLook.POWER_THIN, UiLook.POWER_THICK, along) * 0.5 * (1.0 + _jump) + grown
		outside.append(way * (UiLook.POWER_RADIUS + half + sin(along * 11.0) * 0.6))
		inside.append(way * (UiLook.POWER_RADIUS - half + sin(along * 14.0) * 0.6))
	var shape := outside.duplicate()
	if ragged:
		for i in RAGGED.size():
			var hair := head + RAGGED[i] * much
			shape.append(outside[-1].lerp(inside[-1], (i + 0.5) / RAGGED.size()).rotated(hair - head))
	else:
		shape.append_array(_rounded(outside[-1], inside[-1]))
	inside.reverse()
	shape.append_array(inside)
	shape.append_array(_rounded(inside[-1], outside[0]))
	draw_colored_polygon(shape, colour)
	shape.append(shape[0])
	draw_polyline(shape, colour, 1.0, true)


## Half a circle from one point to the other, on the left of the way there.
static func _rounded(from: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var middle := (from + to) * 0.5
	for i in range(1, ROUND):
		points.append(middle + (from - middle).rotated(PI * i / ROUND))
	return points
