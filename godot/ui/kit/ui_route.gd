class_name UiRoute
extends Control
## The run as somebody drew it on the back of the map: a dotted road through the valley to a cross, the sun over it, and
## the truck bouncing along it with the statue rocking on its trailer, three of the crew hopping on it and one who fell
## off running after it. Only a drawing, and it moves only while it is looked at: a place is loading.
## Without the story (`story` off) it is the map itself: the stops along the road by name, and a red cross where the truck
## is now. That is the pause.

const STEPS := 44
const PEN := 4.5                        ## pixels wide
const TRUCK := 78.0                     ## pixels: half its length
const DRIVES := 0.045                   ## of the road, a second
const FROM := 0.27                      ## where it sets out, and how far it gets before it starts again
const TO := 0.9
const HOPS := 8.0                       ## radians a second
const HOP := 0.3                        ## how high they hop, in truck halves
const BEHIND := 0.215                   ## of the road: where the one who fell off runs
const NAMES := 18                       ## pixels: the size the stops' names are written at
const RING := 7.0                       ## pixels: a stop on the map
const ROAD_POINTS := 60                 ## of the road, that a name keeps off
const DROPS: Array[float] = [29.0, -14.0, 63.0, -48.0, 97.0]      ## pixels from a stop to its name's line: under it, over it, further
const GUY := 0.2                       ## his radius

@export var story := true               ## the truck and its crew, on their way
@export var least := Vector2.ZERO       ## the room it asks for

var marks: Dictionary[float, String] = {}:     ## the map: what lies along the road (0 to 1) and what it is called
	set(now):
		marks = now
		queue_redraw()
var here := -1.0:                       ## the map: where the truck is; less than 0: not said
	set(share):
		here = share
		queue_redraw()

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
		set_process(story and is_visible_in_tree())


func _get_minimum_size() -> Vector2:
	return least


func _process(delta: float) -> void:
	_since += delta
	along = FROM + fposmod(along - FROM + delta * DRIVES, TO - FROM)


func _draw() -> void:
	var look := UiLook.STYLE
	var pencil := Color(look.pencil, 0.55)
	for butte: Vector2 in [Vector2(0.2, 0.5), Vector2(0.47, 0.44), Vector2(0.74, 0.43)]:
		_butte(butte * size - Vector2(size.x * (0.0 if story else 0.08), 0.0 if story else size.y * 0.1), size.y * 0.085 * (1.0 + butte.x), pencil)
	var sun := size * Vector2(0.86, 0.17)
	draw_arc(sun, size.y * 0.045, 0.0, TAU, 24, pencil, PEN * 0.75, true)
	for ray in 9:
		var way := Vector2.from_angle(TAU * ray / 9.0 + 0.2)
		draw_line(sun + way * size.y * 0.062, sun + way * size.y * (0.082 + 0.012 * (ray % 2)), pencil, PEN * 0.75, true)
	for i in range(0, STEPS, 2):
		draw_line(_at(float(i) / STEPS), _at((i + 0.9) / STEPS), look.ink, PEN, true)
	var home := _at(0.0)
	if story:                              # (on the map the start is a stop like the others)
		draw_polyline(PackedVector2Array([home + Vector2(-16, 0), home + Vector2(-16, -20), home + Vector2(0, -34), home + Vector2(16, -20), home + Vector2(16, 0)]), look.ink, PEN, true)
	if not story:
		_map(look)
		return
	_cross(_at(1.0) + Vector2(22.0, -4.0), 1.0, look)
	var late := _at(along - BEHIND)
	for puff in 3:                          # (the dust he runs in)
		draw_arc(late + Vector2(-TRUCK * (0.5 + puff * 0.28), -4.0 - puff * 3.0), 5.0 - puff, PI * 0.9, TAU * 1.05, 8, pencil, PEN * 0.6, true)
	_guy(late + Vector2(0.0, -TRUCK * (GUY + 0.16 + HOP * 1.3 * absf(sin(_since * HOPS * 1.3)))), look.accent, look, true)
	_truck(_at(along) + Vector2(0.0, -3.0 * absf(sin(_since * HOPS * 0.5))), (_at(along + 0.02) - _at(along - 0.02)).angle() + sin(_since * HOPS) * 0.025, look)


## The road, from its start (0) to the buyer (1).
func _at(share: float) -> Vector2:
	if not story:                          # (the map alone has the sheet's room to wind in)
		return Vector2(lerpf(size.x * 0.07, size.x * 0.92, share), size.y * (0.56 - share * 0.06) + sin(share * TAU * 1.2) * size.y * 0.11)
	return Vector2(lerpf(size.x * 0.13, size.x * 0.84, share), size.y * (0.7 - share * 0.1) + sin(share * TAU * 1.2) * size.y * 0.07)


func _butte(foot: Vector2, high: float, pen: Color) -> void:
	draw_polyline(PackedVector2Array([foot + Vector2(-high * 1.5, 0), foot + Vector2(-high * 0.8, -high * 0.35), foot + Vector2(-high * 0.62, -high),
			foot + Vector2(high * 0.5, -high * 1.06), foot + Vector2(high * 0.7, -high * 0.3), foot + Vector2(high * 1.4, 0)]), pen, PEN * 0.75, true)
	draw_line(foot + Vector2(-high * 0.5, -high * 0.62), foot + Vector2(high * 0.45, -high * 0.66), pen, PEN * 0.5, true)


func _cross(at: Vector2, big: float, look: UiStyle) -> void:
	for arm: Vector2 in [Vector2(15, 17), Vector2(16, -15)]:
		draw_line(at - arm * big, at + arm * big, look.grease, PEN * 1.6, true)


## The stops ringed in pen, each name where there is room for it (under the road, over it, further off: never across the
## road or another name); the last one has the buyer's flag; and the cross in grease pencil: you are here.
func _map(look: UiStyle) -> void:
	var road := PackedVector2Array()
	for step in ROAD_POINTS + 1:
		road.append(_at(float(step) / ROAD_POINTS))
	var last := _at(1.0)
	var taken: Array[Rect2] = [Rect2(last + Vector2(-2.0, -36.0), Vector2(30.0, 30.0))]
	var truck := _at(clampf(here, 0.0, 1.0)) + Vector2(0.0, -2.0)
	var words := "you are here"
	var room := look.big_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, look.small_size + 3).x
	var said := Vector2(clampf(truck.x - room * 0.5, 2.0, maxf(size.x - room - 2.0, 2.0)), truck.y - 22.0)
	if here >= 0.0:
		taken.append(Rect2(said + Vector2(0.0, -look.small_size), Vector2(room, look.small_size + 6.0)))
		taken.append(Rect2(truck - Vector2(12.0, 12.0), Vector2(24.0, 24.0)))
	for share: float in marks:
		var at := _at(share)
		draw_circle(at, RING, look.paper_lit, true, -1.0, true)
		draw_arc(at, RING, 0.0, TAU, 14, look.ink, PEN * 0.7, true)
		var wide := look.font.get_string_size(marks[share], HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAMES).x
		var from := clampf(at.x - wide * 0.5, 2.0, maxf(size.x - wide - 2.0, 2.0))
		var line := DROPS[0]
		for drop: float in DROPS:
			line = drop
			if _is_free(Rect2(from, at.y + drop - NAMES + 2.0, wide, NAMES + 2.0), taken, road):
				break
		taken.append(Rect2(from, at.y + line - NAMES + 2.0, wide, NAMES + 2.0))
		var stem := Vector2(0.0, line - NAMES) if line > 0.0 else Vector2(0.0, line + 5.0)
		if absf(stem.y) > RING + 6.0:
			draw_line(at + Vector2(0.0, (RING + 2.0) * signf(line)), at + stem, Color(look.pencil, 0.5), 1.5, true)
		draw_string(look.font, Vector2(from, at.y + line), marks[share], HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAMES, look.pencil)
	draw_line(last, last + Vector2(3.0, -34.0), look.ink, PEN * 0.8, true)
	draw_colored_polygon(PackedVector2Array([last + Vector2(3.0, -34.0), last + Vector2(26.0, -27.0), last + Vector2(2.0, -19.0)]), look.accent)
	if here >= 0.0:
		_cross(truck, 0.62, look)
		draw_string(look.big_font, said, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, look.small_size + 3, look.grease)


## Whether a name can be written there: on nothing written already, and not across the road.
func _is_free(spot: Rect2, taken: Array[Rect2], road: PackedVector2Array) -> bool:
	var around := spot.grow(3.0)
	for other: Rect2 in taken:
		if around.intersects(other):
			return false
	for point: Vector2 in road:
		if around.grow(2.0).has_point(point):
			return false
	return true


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
