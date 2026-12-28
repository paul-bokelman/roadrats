class_name UiRoute
extends Control
## The run as somebody drew it on the back of the map: a dotted road through the valley to a cross, the sun over it, and
## the truck on its way with the statue pointing ahead. Only a drawing: it is looked at while a place loads.

const STEPS := 44
const PEN := 4.0                        ## pixels wide
const TRUCK := 44.0                     ## pixels: half its length

@export_range(0.0, 1.0) var along := 0.3:      ## how far the truck has got
	set(share):
		along = share
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var look := UiLook.STYLE
	var pencil := Color(look.pencil, 0.55)
	for butte: Vector2 in [Vector2(0.2, 0.5), Vector2(0.47, 0.44), Vector2(0.74, 0.36)]:
		_butte(butte * size, size.y * 0.085 * (1.0 + butte.x), pencil)
	var sun := size * Vector2(0.86, 0.17)
	draw_arc(sun, size.y * 0.045, 0.0, TAU, 24, pencil, PEN * 0.75, true)
	for ray in 9:
		var way := Vector2.from_angle(TAU * ray / 9.0 + 0.2)
		draw_line(sun + way * size.y * 0.062, sun + way * size.y * (0.082 + 0.012 * (ray % 2)), pencil, PEN * 0.75, true)
	for i in range(0, STEPS, 2):
		draw_line(_at(float(i) / STEPS), _at((i + 0.9) / STEPS), look.ink, PEN, true)
	var home := _at(0.0)
	draw_polyline(PackedVector2Array([home + Vector2(-16, 0), home + Vector2(-16, -20), home + Vector2(0, -34), home + Vector2(16, -20), home + Vector2(16, 0)]), look.ink, PEN, true)
	var cross := _at(1.0) + Vector2(22.0, -4.0)
	for arm: Vector2 in [Vector2(15, 17), Vector2(16, -15)]:
		draw_line(cross - arm, cross + arm, look.grease, PEN * 1.6, true)
	_truck(_at(along), (_at(along + 0.02) - _at(along - 0.02)).angle(), look)


## The road, from its start (0) to the buyer (1).
func _at(share: float) -> Vector2:
	return Vector2(lerpf(size.x * 0.13, size.x * 0.84, share), size.y * (0.7 - share * 0.1) + sin(share * TAU * 1.2) * size.y * 0.07)


func _butte(foot: Vector2, high: float, pen: Color) -> void:
	draw_polyline(PackedVector2Array([foot + Vector2(-high * 1.5, 0), foot + Vector2(-high * 0.8, -high * 0.35), foot + Vector2(-high * 0.62, -high),
			foot + Vector2(high * 0.5, -high * 1.06), foot + Vector2(high * 0.7, -high * 0.3), foot + Vector2(high * 1.4, 0)]), pen, PEN * 0.75, true)
	draw_line(foot + Vector2(-high * 0.5, -high * 0.62), foot + Vector2(high * 0.45, -high * 0.66), pen, PEN * 0.5, true)


## Seen from its side, driving to the right: a cab, a bed, a trailer, and on it the statue, pointing.
func _truck(at: Vector2, lean: float, look: UiStyle) -> void:
	draw_set_transform(at + Vector2(0.0, -TRUCK * 0.5), lean)
	var ink := look.ink
	var body := PackedVector2Array([Vector2(-0.2, 0.1), Vector2(-0.2, -0.3), Vector2(0.5, -0.3), Vector2(0.5, -0.75), Vector2(0.9, -0.72),
			Vector2(1.02, -0.3), Vector2(1.3, -0.24), Vector2(1.3, 0.1), Vector2(-0.2, 0.1)])
	draw_colored_polygon(Transform2D(0.0, Vector2.ONE * TRUCK, 0.0, Vector2.ZERO) * body.slice(0, -1), look.paper_lit)
	draw_polyline(Transform2D(0.0, Vector2.ONE * TRUCK, 0.0, Vector2.ZERO) * body, ink, PEN, true)
	var deck := PackedVector2Array([Vector2(-1.7, 0.1), Vector2(-1.7, -0.08), Vector2(-0.4, -0.08), Vector2(-0.4, 0.1), Vector2(-1.7, 0.1)])
	draw_polyline(Transform2D(0.0, Vector2.ONE * TRUCK, 0.0, Vector2.ZERO) * deck, ink, PEN, true)
	draw_line(Vector2(-0.4, 0.04) * TRUCK, Vector2(-0.2, 0.04) * TRUCK, ink, PEN, true)
	for wheel: float in [-1.05, 0.05, 1.0]:
		draw_circle(Vector2(wheel, 0.2) * TRUCK, TRUCK * 0.2, look.paper_lit, true, -1.0, true)
		draw_arc(Vector2(wheel, 0.2) * TRUCK, TRUCK * 0.2, 0.0, TAU, 16, ink, PEN, true)
	var feet := Vector2(-1.05, -0.08) * TRUCK
	var chest := feet + Vector2(0.0, -0.62) * TRUCK
	draw_line(feet + Vector2(-0.14, 0.0) * TRUCK, chest, look.grease, PEN, true)
	draw_line(feet + Vector2(0.14, 0.0) * TRUCK, chest, look.grease, PEN, true)
	draw_line(chest, chest + Vector2(0.55, -0.3) * TRUCK, look.grease, PEN, true)
	draw_line(chest, chest + Vector2(-0.2, 0.3) * TRUCK, look.grease, PEN, true)
	draw_circle(chest + Vector2(0.0, -0.26) * TRUCK, TRUCK * 0.17, look.grease, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
