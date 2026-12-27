@tool
class_name PaintBox
extends StyleBox
## A painted shape behind a control: brushed on, or (small things: keys, dots) cut out by hand. No two on a screen are quite alike,
## and each stays as it is. The wear is only at the edges: what is written on it stays clean.

enum Kind { BRUSH, CUT }

@export var kind := Kind.BRUSH
@export var fill := Color.WHITE
@export var under := Color(0, 0, 0, 0)     ## its side, showing below it; clear: none
@export var mark := Color(0, 0, 0, 0)      ## a dab at its left end; clear: none
@export var wonk := 3.0
@export var rough := 12.0
@export var corner := 4.0
@export var thick := 4.0
@export var streaks := 0.5

const CLOSE := 0.25                        ## pixels
const SMALL := 6.0                         ## anything lower than this is a plain bar


static func make(look: UiStyle, colour: Color, sides: float, ends: float) -> PaintBox:
	var box := PaintBox.new()
	box.kind = look.kind
	box.fill = colour
	box.wonk = look.wonk
	box.rough = look.rough
	box.corner = look.corner
	box.streaks = look.streaks
	box.thick = 0.0
	box.content_margin_left = sides
	box.content_margin_right = sides
	box.content_margin_top = ends
	box.content_margin_bottom = ends
	return box


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0 or fill.a <= 0.0:
		return
	if rect.size.y < SMALL or rect.size.x < SMALL:
		RenderingServer.canvas_item_add_rect(item, rect, fill)
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = item.get_id() * 7919
	var shape := outline(rect.size, kind, wonk, rough, corner, dice)
	if under.a > 0.0 and thick > 0.0:
		_add(item, shape, rect.position + Vector2(0.0, thick), under)
	_add(item, shape, rect.position, fill)
	_wear(item, rect, dice)
	if mark.a > 0.0:
		var high := rect.size.y * 0.56
		_add(item, outline(Vector2(maxf(high * 0.24, 6.0), high), Kind.CUT, 1.5, 0.0, 2.0, dice),
				rect.position + Vector2(rect.size.y * 0.24, (rect.size.y - high) * 0.5), mark)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(maxf(thick, wonk) + 2.0)


static func _add(item: RID, shape: PackedVector2Array, at: Vector2, colour: Color) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in shape:                # (points on top of each other can't be filled)
		if points.is_empty() or (p.distance_to(points[-1]) > CLOSE and p.distance_to(points[0]) > CLOSE):
			points.append(p)
	if Geometry2D.triangulate_polygon(points).is_empty():
		points = Geometry2D.convex_hull(shape)
		points.resize(maxi(points.size() - 1, 0))
	if points.size() > 2:
		RenderingServer.canvas_item_add_polygon(item, Transform2D(0.0, at) * points, PackedColorArray([colour]))


## A few lighter hairs of paint along it. Never strong enough to get in the way of a word.
func _wear(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	if streaks <= 0.0 or kind == Kind.CUT:
		return
	for i in int(rect.size.y / 9.0):
		var long := rect.size.x * dice.randf_range(0.08, 0.34)
		var left := dice.randf_range(rough, maxf(rect.size.x - long - rough, rough + 1.0))
		var y := rect.size.y * dice.randf_range(0.10, 0.90)
		var high := dice.randf_range(1.0, 2.2)
		var tone := fill.lightened(0.12) if dice.randf() < 0.6 else fill.darkened(0.14)
		tone.a = fill.a * streaks * 0.7
		RenderingServer.canvas_item_add_rect(item, Rect2(rect.position + Vector2(left, y), Vector2(minf(long, rect.size.x - left - rough), high)), tone)


## The edge of a shape this large, from its top left corner, clockwise (y down).
static func outline(size: Vector2, how: Kind, wonky: float, worn: float, round_: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var most := minf(size.x, size.y)
	if how == Kind.BRUSH:
		return _brushed(size, minf(worn, size.x * 0.2), minf(wonky, most * 0.08), dice)
	return _cut_out(size, minf(wonky, most * 0.16), minf(round_, most * 0.45), dice)


## Long edges that waver a little, and ends where the bristles left off.
static func _brushed(size: Vector2, worn: float, waver: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := maxi(int(size.x / 46.0), 3)
	var phase := dice.randf() * TAU
	var hairs := maxi(int(size.y / 5.0), 3)
	for i in range(1, steps):
		out.append(Vector2(lerpf(worn, size.x - worn, float(i) / steps), waver * (0.5 + 0.5 * sin(phase + i * 1.7))))
	for i in hairs:
		var reach := size.x - worn * dice.randf() * (1.0 if i % 2 else 0.35)
		out.append(Vector2(reach, size.y * i / hairs + 0.4))
		out.append(Vector2(reach - worn * 0.10, size.y * (i + 1) / hairs - 0.4))
	for i in range(1, steps):
		out.append(Vector2(lerpf(size.x - worn, worn, float(i) / steps), size.y - waver * (0.5 + 0.5 * sin(phase + 2.0 + i * 2.1))))
	for i in hairs:
		var reach := worn * dice.randf() * (0.7 if i % 2 else 0.2)
		out.append(Vector2(reach + worn * 0.06, size.y * (hairs - i) / hairs - 0.4))
		out.append(Vector2(reach, size.y * (hairs - i - 1) / hairs + 0.4))
	return out


## Scissors: no side quite straight, no corner quite square, every corner soft.
static func _cut_out(size: Vector2, stray: float, soft: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners: Array[Vector2] = []
	for at: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var inward := (size * 0.5 - at).sign()
		corners.append(at + inward * Vector2(dice.randf() * stray * 1.6, dice.randf() * stray))
	for i in 4:
		var here := corners[i]
		var before := here.move_toward(corners[posmod(i - 1, 4)], soft)
		var after := here.move_toward(corners[(i + 1) % 4], soft)
		for step in 7:
			var t := step / 6.0
			out.append(before.lerp(here, t).lerp(here.lerp(after, t), t))
		var next := corners[(i + 1) % 4]
		var bow := (next - here).orthogonal().normalized() * dice.randf_range(-0.35, 0.35) * stray
		out.append(here.lerp(next, 0.5) + bow)
	return out
