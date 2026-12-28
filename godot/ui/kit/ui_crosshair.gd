class_name UiCrosshair
extends Control
## A dot where he aims, always there, that says what his hands could do without a word: a ring pencilled round it when there
## is something to use, an open hand when a rail or a friend is in reach, a fist while he holds on. Left of it, while he winds up, one stroke of paint that starts thin at its foot and gets
## fatter: how far he has got. All the way, it changes colour and gives a little jump; let go, and it is gone at once, softly.

enum Aim { DOT, RING, HAND, GRIP }

const RING := 10.5                      ## pixels: its radius
const RING_TURNS := 1.12                ## once round and a little further, as a pencil does
const PEN := 2.6                        ## how wide the shapes are drawn
const POPS := 0.35                      ## how much smaller a new shape begins
const FINGERS: Array[Vector2] = [Vector2(-9.5, -11.0), Vector2(-3.5, -15.0), Vector2(3.0, -15.5), Vector2(9.0, -12.0)]
const THUMB: Array[Vector2] = [Vector2(-6.5, 3.0), Vector2(-14.5, -2.5)]
const PALM := 7.5                       ## its radius; it lies this far under the middle too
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

var aim := Aim.DOT:
	set(how):
		if how != aim:
			aim = how
			_pop = POPS
			_move(^"_pop", 0.0)
			queue_redraw()

var _pop := 0.0                         ## a new shape springs up from smaller
var _painted := 0.0                     ## what is drawn: stays while it fades
var _there := 0.0                       ## how much of it can be seen
var _jump := 0.0
var _tween: Tween


func _draw() -> void:
	if _there > 0.0 and _painted > LEAST:
		var look := UiLook.STYLE
		var full := _painted >= 1.0
		_stroke(_painted, EDGE, Color(look.under, 0.9 * _there), not full)      # (dark round the paint only: nothing to fill up)
		_stroke(_painted, 0.0, Color(look.grease if full else look.accent, _there), not full)
	for pass_ in 2:
		var colour := UiLook.STYLE.text if pass_ else UiLook.STYLE.under
		var more := 0.0 if pass_ else UiLook.DOT_EDGE
		match aim:
			Aim.RING: _ring(colour, more)
			Aim.HAND: _hand(colour, more, true)
			Aim.GRIP: _hand(colour, more, false)
		if aim == Aim.DOT or aim == Aim.RING:
			draw_circle(Vector2.ZERO, UiLook.DOT_RADIUS + more, colour, true, -1.0, true)
	if aim == Aim.GRIP:                    # (the thumb lies across the fist)
		draw_line(Vector2(-PALM, 2.5) * (1.0 - _pop), Vector2(3.0, 5.0) * (1.0 - _pop), UiLook.STYLE.under, UiLook.DOT_EDGE, true)


## Pencilled round the dot: it does not quite meet itself.
func _ring(colour: Color, more: float) -> void:
	var points := PackedVector2Array()
	for i in STEPS * 2 + 1:
		var along := float(i) / (STEPS * 2)
		var angle := -2.3 + along * TAU * RING_TURNS
		points.append(Vector2(cos(angle), sin(angle) * 0.94) * RING * (1.0 - _pop) * (0.93 + along * 0.14))
	_line(points, colour, more)


## A small mitten of a hand: open, its fingers spread; closed, they are knuckles on a fist.
func _hand(colour: Color, more: float, open: bool) -> void:
	var grown := 1.0 - _pop
	var palm := Vector2(0.0, PALM * 0.5) * grown
	draw_circle(palm, (PALM + (0.0 if open else 1.0)) * grown + more, colour, true, -1.0, true)
	for i in FINGERS.size():
		var root := Vector2(lerpf(-5.5, 5.5, i / 3.0), -1.0) * grown
		if open:
			_line(PackedVector2Array([root, FINGERS[i] * grown]), colour, more + 0.6)
		else:
			draw_circle(root + Vector2(0.0, -2.5) * grown, 3.2 * grown + more, colour, true, -1.0, true)
	if open:
		_line(PackedVector2Array([THUMB[0] * grown, THUMB[1] * grown]), colour, more + 0.6)


## A stroke with round ends.
func _line(points: PackedVector2Array, colour: Color, more: float) -> void:
	draw_polyline(points, colour, PEN + more * 2.0, true)
	for end: Vector2 in [points[0], points[-1]]:
		draw_circle(end, PEN * 0.5 + more, colour, true, -1.0, true)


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
	if what == ^"_jump":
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
