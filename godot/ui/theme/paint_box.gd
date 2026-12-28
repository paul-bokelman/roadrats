@tool
class_name PaintBox
extends StyleBox
## Something out of the glove box behind a control: a sheet of folded map paper, a strip of masking tape, a scrap cut out
## by hand, a till receipt, a swipe of highlighter, a line ruled in pencil, a ring drawn round a word as round a place on a map. No two on a screen are quite alike, and each
## stays as it is. Nothing here is square.

enum Kind { SHEET, TAPE, SCRAP, RECEIPT, SWIPE, RULE, RINGED }

@export var kind := Kind.SCRAP
@export var fill := Color.WHITE
@export var under := Color(0, 0, 0, 0)     ## its shadow on what it lies on; clear: none
@export var edge := Color(0, 0, 0, 0)      ## a pen line round it; clear: none
@export var mark := Color(0, 0, 0, 0)      ## an arrow in grease pencil at its left end; clear: none
@export var tape := Color(0, 0, 0, 0)      ## a sheet: what holds its top corners; clear: nothing
@export var wonk := 3.0
@export var corner := 4.0
@export var thick := 4.0                   ## how far the shadow falls
@export var creases := 0.5                 ## a sheet: how much its folds show

const CLOSE := 0.25                        ## pixels
const SMALL := 6.0                         ## anything lower than this is a plain bar
const FOLDS_FROM := 220.0                  ## a sheet smaller than this was never folded
const TOOTH := 9.0                         ## of a receipt's torn ends
const TAPE_SIZE := Vector2(74.0, 24.0)     ## the strips over a sheet's corners
const TAPE_LEAN := 0.62                    ## radians
const RING_STEPS := 48
const RING_TURNS := 1.09                   ## a ring goes this many times round
const RING_SQUARE := 0.72                  ## less than 1: it keeps clear of the word's corners
const RING_PEN := 3.2


static func make(look: UiStyle, how: Kind, colour: Color, sides: float, ends: float) -> PaintBox:
	var box := PaintBox.new()
	box.kind = how
	box.fill = colour
	box.wonk = look.wonk
	box.corner = look.corner
	box.creases = look.creases
	box.thick = look.thick
	box.content_margin_left = sides
	box.content_margin_right = sides
	box.content_margin_top = ends
	box.content_margin_bottom = ends
	return box


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0 or fill.a <= 0.0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = item.get_id() * 7919
	if kind == Kind.RULE:
		_rule(item, rect, dice)
		return
	if kind == Kind.RINGED:
		_ringed(item, rect, dice)
		return
	if rect.size.y < SMALL or rect.size.x < SMALL:
		RenderingServer.canvas_item_add_rect(item, rect, fill)
		return
	var shape := outline(rect.size, kind, wonk, corner, dice)
	if under.a > 0.0 and thick > 0.0:
		_add(item, shape, rect.position + Vector2(thick * 0.5, thick), under)
	_add(item, shape, rect.position, fill)
	if kind == Kind.SHEET and rect.size.x > FOLDS_FROM and creases > 0.0:
		_folds(item, rect, dice)
	if kind == Kind.TAPE:
		_sheen(item, rect, dice)
	if edge.a > 0.0:
		_pen(item, shape, rect.position, edge, 1.6)
	if tape.a > 0.0:
		for side in 2:
			var lean := (TAPE_LEAN + dice.randf_range(-0.2, 0.2)) * (-1.0 if side == 0 else 1.0)
			var strip := outline(TAPE_SIZE, Kind.TAPE, 1.0, 0.0, dice)
			var at := rect.position + Vector2(rect.size.x * side + (10.0 if side == 0 else -10.0), 9.0)
			var turned := Transform2D(lean, at) * Transform2D(0.0, -TAPE_SIZE * 0.5) * strip
			RenderingServer.canvas_item_add_polygon(item, turned, PackedColorArray([tape]))
	if mark.a > 0.0:
		_arrow(item, rect, dice)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(maxf(thick, wonk) + (TAPE_SIZE.x * 0.5 if tape.a > 0.0 else 2.0))


static func _add(item: RID, shape: PackedVector2Array, at: Vector2, colour: Color) -> void:
	var points := tidy(shape)
	if points.size() > 2:
		RenderingServer.canvas_item_add_polygon(item, Transform2D(0.0, at) * points, PackedColorArray([colour]))
		_pen(item, points, at, colour, 1.0)                 # (a soft edge: the fill alone is jagged)


## The same shape, so that it can be filled: no two points on top of each other.
static func tidy(shape: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p: Vector2 in shape:
		if points.is_empty() or (p.distance_to(points[-1]) > CLOSE and p.distance_to(points[0]) > CLOSE):
			points.append(p)
	if Geometry2D.triangulate_polygon(points).is_empty():
		points = Geometry2D.convex_hull(shape)
		points.resize(maxi(points.size() - 1, 0))
	return points


## A line all the way round a shape.
static func _pen(item: RID, shape: PackedVector2Array, at: Vector2, colour: Color, wide: float) -> void:
	var round_ := Transform2D(0.0, at) * shape
	round_.append(round_[0])
	RenderingServer.canvas_item_add_polyline(item, round_, PackedColorArray([colour]), wide, true)


## Where the map was folded: a dark line with a light one beside it, and the side beyond a touch darker.
func _folds(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	var dark := Color(0.0, 0.0, 0.0, 0.07 * creases)
	var light := Color(1.0, 1.0, 1.0, 0.55 * creases)
	var inset := wonk * 2.0 + 2.0
	var x := rect.position.x + rect.size.x * dice.randf_range(0.30, 0.42)
	var top := rect.position.y + inset
	var foot := rect.end.y - inset
	var lean := dice.randf_range(-3.0, 3.0)
	RenderingServer.canvas_item_add_rect(item, Rect2(x, top, rect.end.x - inset - x, foot - top), Color(0.0, 0.0, 0.0, 0.018 * creases))
	RenderingServer.canvas_item_add_line(item, Vector2(x, top), Vector2(x + lean, foot), dark, 1.5, true)
	RenderingServer.canvas_item_add_line(item, Vector2(x + 1.6, top), Vector2(x + lean + 1.6, foot), light, 1.2, true)
	if rect.size.y > FOLDS_FROM:
		var y := rect.position.y + rect.size.y * dice.randf_range(0.44, 0.58)
		var left := rect.position.x + inset
		var right := rect.end.x - inset
		lean = dice.randf_range(-3.0, 3.0)
		RenderingServer.canvas_item_add_line(item, Vector2(left, y), Vector2(right, y + lean), dark, 1.5, true)
		RenderingServer.canvas_item_add_line(item, Vector2(left, y + 1.6), Vector2(right, y + lean + 1.6), light, 1.2, true)


## Tape catches the light along it.
func _sheen(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	for i in 2:
		var y := rect.position.y + rect.size.y * dice.randf_range(0.14, 0.86)
		var tone := fill.lightened(0.25) if i == 0 else fill.darkened(0.10)
		tone.a = fill.a * 0.5
		RenderingServer.canvas_item_add_line(item, Vector2(rect.position.x + 8.0, y), Vector2(rect.end.x - 8.0, y + dice.randf_range(-1.0, 1.0)), tone, 1.5, true)


## A line under it, by hand: it wanders a little.
func _rule(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	var points := PackedVector2Array()
	var steps := maxi(int(rect.size.x / 60.0), 2)
	var phase := dice.randf() * TAU
	for i in steps + 1:
		points.append(Vector2(rect.position.x + rect.size.x * i / steps, rect.end.y - 1.0 + sin(phase + i * 1.3) * 0.9))
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([fill]), 1.5, true)


## Round a word, once and a little further, never the same twice: the ends pass each other.
func _ringed(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	var points := PackedVector2Array()
	var half := rect.size * 0.5 + Vector2(wonk, wonk * 0.5)
	var from := dice.randf_range(-2.7, -2.1)
	var lean := dice.randf_range(-0.05, 0.05)
	for i in RING_STEPS + 1:
		var along := float(i) / RING_STEPS
		var angle := from + along * TAU * RING_TURNS
		var way := Vector2(signf(cos(angle)) * pow(absf(cos(angle)), RING_SQUARE), signf(sin(angle)) * pow(absf(sin(angle)), RING_SQUARE))
		points.append(rect.get_center() + (way * half * (0.95 + along * 0.1)).rotated(lean))
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([fill]), RING_PEN, true)


## "This one": drawn quickly, in grease pencil.
func _arrow(item: RID, rect: Rect2, dice: RandomNumberGenerator) -> void:
	var high := minf(rect.size.y, 44.0)
	var middle := rect.position + Vector2(high * 0.42, rect.size.y * 0.5 + dice.randf_range(-1.0, 1.0))
	var long := high * 0.26
	var head := middle + Vector2(long, 0.0)
	var colours := PackedColorArray([mark])
	var shaft := PackedVector2Array([middle - Vector2(long, -1.5), middle + Vector2(0.0, -1.0), head])
	RenderingServer.canvas_item_add_polyline(item, shaft, colours, 3.4, true)
	var barbs := PackedVector2Array([head + Vector2(-long * 0.7, -long * 0.62), head, head + Vector2(-long * 0.62, long * 0.7)])
	RenderingServer.canvas_item_add_polyline(item, barbs, colours, 3.4, true)


## The edge of a shape this large, from its top left corner, clockwise (y down).
static func outline(size: Vector2, how: Kind, wonky: float, round_: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var most := minf(size.x, size.y)
	match how:
		Kind.TAPE: return _torn(size, minf(wonky, most * 0.08), dice)
		Kind.RECEIPT: return _pinked(size, dice)
		Kind.SWIPE: return _swiped(size, minf(12.0, size.x * 0.2), minf(wonky, most * 0.08), dice)
	return _cut_out(size, minf(wonky, most * 0.16), minf(round_, most * 0.45), dice)


## A strip torn off the roll: long edges that are nearly straight, ends that are anything but.
static func _torn(size: Vector2, waver: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var teeth := maxi(int(size.y / 6.0), 3)
	var deep := minf(size.y * 0.22, 7.0)
	var steps := maxi(int(size.x / 90.0), 2)
	var phase := dice.randf() * TAU
	for i in range(1, steps):
		out.append(Vector2(lerpf(deep, size.x - deep, float(i) / steps), waver * 0.5 * (1.0 + sin(phase + i * 1.9))))
	for i in teeth + 1:
		out.append(Vector2(size.x - deep * dice.randf(), size.y * i / teeth))
	for i in range(1, steps):
		out.append(Vector2(lerpf(size.x - deep, deep, float(i) / steps), size.y - waver * 0.5 * (1.0 + sin(phase + 2.0 + i * 2.3))))
	for i in teeth + 1:
		out.append(Vector2(deep * dice.randf(), size.y * (teeth - i) / teeth))
	return out


## Out of the till: straight sides, and a row of teeth where it was torn off, top and bottom.
static func _pinked(size: Vector2, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var teeth := maxi(int(size.x / TOOTH), 2)
	var lean := dice.randf_range(-2.0, 2.0)
	for i in teeth * 2 + 1:
		out.append(Vector2(size.x * i / (teeth * 2.0), (TOOTH * 0.5 if i % 2 else 0.0) + lean * i / (teeth * 2.0)))
	for i in teeth * 2 + 1:
		out.append(Vector2(size.x * (1.0 - i / (teeth * 2.0)), size.y - (TOOTH * 0.5 if i % 2 else 0.0)))
	return out


## One pass of a highlighter: long edges that waver, a blunt start and an end where it lifted off.
static func _swiped(size: Vector2, worn: float, waver: float, dice: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := maxi(int(size.x / 46.0), 3)
	var phase := dice.randf() * TAU
	var slant := size.y * 0.16
	for i in steps + 1:
		out.append(Vector2(lerpf(slant, size.x, float(i) / steps), waver * (0.5 + 0.5 * sin(phase + i * 1.7))))
	out.append(Vector2(size.x - worn * dice.randf_range(0.2, 0.6), size.y * 0.5))
	for i in steps + 1:
		out.append(Vector2(lerpf(size.x - slant, 0.0, float(i) / steps), size.y - waver * (0.5 + 0.5 * sin(phase + 2.0 + i * 2.1))))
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
