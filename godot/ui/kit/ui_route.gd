class_name UiRoute
extends Control
## The run as somebody drew it on the back of the map: a dotted road through the valley to a cross, the sun over it, and
## the truck bouncing along it with the statue rocking on its trailer, three of the crew hopping on it and one who fell
## off running after it. Only a drawing, and it moves only while it is looked at: a place is loading.

const STEPS := 44
const PEN := 4.5                        ## pixels wide
const TRUCK := 78.0                     ## pixels: half its length
const DRIVES := 0.045                   ## of the road, a second
const FROM := 0.27                      ## where it sets out, and how far it gets before it starts again
const TO := 0.9
const HOPS := 8.0                       ## radians a second
const HOP := 0.3                        ## how high they hop, in truck halves
const BEHIND := 0.215                   ## of the road: where the one who fell off runs
const GUY := 0.2                       ## his radius

var _since := 0.0

@export_range(0.0, 1.0) var along := 0.45:      ## how far the truck has got
	set(share):
		along = share
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_READY:
		set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_since += delta
	along = FROM + fposmod(along - FROM + delta * DRIVES, TO - FROM)


func _draw() -> void:
	var look := UiLook.STYLE
	var pencil := Color(look.pencil, 0.55)
	for butte: Vector2 in [Vector2(0.2, 0.5), Vector2(0.47, 0.44), Vector2(0.74, 0.43)]:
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
	var late := _at(along - BEHIND)
	for puff in 3:                          # (the dust he runs in)
		draw_arc(late + Vector2(-TRUCK * (0.5 + puff * 0.28), -4.0 - puff * 3.0), 5.0 - puff, PI * 0.9, TAU * 1.05, 8, pencil, PEN * 0.6, true)
	_guy(late + Vector2(0.0, -TRUCK * (GUY + 0.16 + HOP * 1.3 * absf(sin(_since * HOPS * 1.3)))), look.accent, look, true)
	_truck(_at(along) + Vector2(0.0, -3.0 * absf(sin(_since * HOPS * 0.5))), (_at(along + 0.02) - _at(along - 0.02)).angle() + sin(_since * HOPS) * 0.025, look)


## The road, from its start (0) to the buyer (1).
func _at(share: float) -> Vector2:
	return Vector2(lerpf(size.x * 0.13, size.x * 0.84, share), size.y * (0.7 - share * 0.1) + sin(share * TAU * 1.2) * size.y * 0.07)


func _butte(foot: Vector2, high: float, pen: Color) -> void:
	draw_polyline(PackedVector2Array([foot + Vector2(-high * 1.5, 0), foot + Vector2(-high * 0.8, -high * 0.35), foot + Vector2(-high * 0.62, -high),
			foot + Vector2(high * 0.5, -high * 1.06), foot + Vector2(high * 0.7, -high * 0.3), foot + Vector2(high * 1.4, 0)]), pen, PEN * 0.75, true)
	draw_line(foot + Vector2(-high * 0.5, -high * 0.62), foot + Vector2(high * 0.45, -high * 0.66), pen, PEN * 0.5, true)


## One of the crew, as a child would draw him: round, two legs, two arms that go up when he is in the air.
func _guy(at: Vector2, colour: Color, look: UiStyle, in_the_air: bool) -> void:
	var round_ := TRUCK * GUY
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(side * round_ * 0.45, round_ * 0.8), at + Vector2(side * round_ * 0.6, round_ * 1.55), look.ink, PEN * 0.75, true)
		var hand := Vector2(side * round_ * 1.7, -round_ * 1.1) if in_the_air else Vector2(side * round_ * 1.6, round_ * 0.5)
		draw_line(at + Vector2(side * round_ * 0.8, 0.0), at + hand, look.ink, PEN * 0.75, true)
	draw_circle(at, round_, colour, true, -1.0, true)
	draw_arc(at, round_, 0.0, TAU, 16, look.ink, PEN * 0.75, true)
	draw_arc(at + Vector2(round_ * 0.25, round_ * 0.1), round_ * 0.4, 0.2, PI - 0.2, 6, look.ink, PEN * 0.6, true)      # he is laughing
	for eye: float in [-0.1, 0.55]:
		draw_circle(at + Vector2(round_ * eye, -round_ * 0.3), round_ * 0.13, look.ink, true, -1.0, true)


## The cargo: fat, white, on its plinth, one arm out to where they are going. It rocks.
func _statue(feet: Vector2, rocks: float, look: UiStyle) -> void:
	var body := PackedVector2Array()
	for i in 13:
		var turn := TAU * i / 12.0
		body.append(Vector2(sin(turn) * 0.19, -0.42 - cos(turn) * 0.3).rotated(rocks) * TRUCK)
	var shoulder := Vector2(0.1, -0.55).rotated(rocks) * TRUCK
	var hand := Vector2(0.62, -0.86).rotated(rocks) * TRUCK
	var head := Vector2(0.0, -0.86).rotated(rocks) * TRUCK
	var plinth := PackedVector2Array([Vector2(-0.26, 0.0), Vector2(-0.22, -0.14), Vector2(0.22, -0.14), Vector2(0.26, 0.0), Vector2(-0.26, 0.0)])
	draw_colored_polygon(Transform2D(0.0, feet) * (Transform2D(0.0, Vector2.ONE * TRUCK, 0.0, Vector2.ZERO) * plinth.slice(0, -1)), look.paper_lit)
	draw_polyline(Transform2D(0.0, feet) * (Transform2D(0.0, Vector2.ONE * TRUCK, 0.0, Vector2.ZERO) * plinth), look.ink, PEN * 0.8, true)
	draw_line(feet + shoulder, feet + hand, look.ink, PEN * 2.6, true)
	draw_circle(feet + hand, PEN * 1.3, look.ink, true, -1.0, true)
	draw_colored_polygon(Transform2D(0.0, feet) * body.slice(0, -1), look.paper_lit)
	draw_polyline(Transform2D(0.0, feet) * body, look.ink, PEN * 0.8, true)
	draw_line(feet + shoulder, feet + hand, look.paper_lit, PEN * 1.2, true)
	draw_circle(feet + hand, PEN * 0.6, look.paper_lit, true, -1.0, true)
	draw_circle(feet + head, TRUCK * 0.15, look.paper_lit, true, -1.0, true)
	draw_arc(feet + head, TRUCK * 0.15, 0.0, TAU, 16, look.ink, PEN * 0.8, true)
	for leaf: float in [-0.5, 0.0, 0.5]:                # (his laurels)
		draw_line(feet + head + Vector2(leaf * 0.2, -0.13).rotated(rocks) * TRUCK, feet + head + Vector2(leaf * 0.34, -0.22).rotated(rocks) * TRUCK, look.accent.darkened(0.1), PEN * 0.9, true)


## Seen from its side, driving to the right: a cab, a bed, a trailer, and on it the statue, pointing.
func _truck(at: Vector2, lean: float, look: UiStyle) -> void:
	draw_set_transform(at + Vector2(0.0, -TRUCK * 0.41), lean)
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
	for rider in 3:                        # (two on the bed, one on the cab's roof)
		var hop := absf(sin(_since * HOPS + rider * 1.9)) * HOP
		var seat := Vector2(0.72, -0.74) if rider == 2 else Vector2(-0.02 + rider * 0.36, -0.3)
		_guy((seat + Vector2(0.0, -GUY - 0.1 - hop)) * TRUCK, [look.accent, look.paper_lit, look.good][rider], look, hop > HOP * 0.5)
	_statue(Vector2(-1.05, -0.08) * TRUCK, sin(_since * HOPS * 0.5) * 0.09, look)
	draw_set_transform(Vector2.ZERO)
