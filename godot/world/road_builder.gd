class_name RoadBuilder
extends RefCounted
## Lays a road: drives along the plan two metres at a time, steering and climbing as each stretch asks, never more sharply
## than a truck can take. A layout that leaves the region or comes too near itself is thrown away and laid again.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const Kind := RoadStretch.Kind
const MOST_TRIES := 60
const LOOK_AHEAD := 150.0                 ## how far along the sweep it steers for

var _dice := RandomNumberGenerator.new()
var _road: Road
var _sweep: PackedVector2Array
var _target := 0
var _place := Vector3.ZERO
var _heading := 0.0
var _bend := 0.0                          ## 1 / radius, to the left
var _slope := 0.0
var _climb_side := 1.0                    ## the ledge's drop is on this side: 1 left, -1 right
var _extras := RandomNumberGenerator.new()               ## for what is added to a road that fits: the valley, troubles, finds
var _pitches: Array[Vector2] = []         ## steep loose climbs: from, to


func build(new_seed: int) -> Road:
	for attempt in MOST_TRIES:
		_dice.seed = hash([new_seed, attempt])
		_lay(RoadPlan.order(_dice))
		_road.seed_ = new_seed
		_road.tries = attempt + 1
		if _fits():
			break
		if attempt == MOST_TRIES - 1:
			push_error("no road fits for seed %d" % new_seed)
	_road.close()
	_extras.seed = hash([new_seed, "valley"])
	RoadValley.shape(_road, _extras)
	RoadExtras.add(_road, _extras, _pitches)
	return _road


func _lay(plan: Array[RoadStretch]) -> void:
	_road = Road.new()
	_road.stretches = plan
	_sweep = RoadPlan.sweep(_dice)
	_target = 0
	_place = Vector3(_sweep[0].x, 0.0, _sweep[0].y)
	_heading = _towards(_sweep[mini(16, _sweep.size() - 1)])
	_bend = 0.0
	_slope = 0.0
	_pitches = []
	for stretch: RoadStretch in plan:
		stretch.from = _road.points.size() * Road.STEP
		if stretch.kind == Kind.CLIMB:
			_lay_climb(stretch)
		else:
			_lay_plain(stretch)
	_mark_places()


# --- Stretches ---

func _lay_plain(stretch: RoadStretch) -> void:
	var count := roundi(stretch.length / Road.STEP)
	var phase := _dice.randf() * TAU
	var hill := 170.0 + _dice.randf() * 50.0
	var washes := _washes(stretch)
	var pitch := stretch.length * _dice.randf_range(0.5, 0.62) if stretch.kind == Kind.HILLS else -1000.0
	var down := clampf(-_place.y / 700.0, -0.04, 0.04) if stretch.kind != Kind.FLATS else clampf(-_place.y / 1500.0, -0.02, 0.02)
	for i in count:
		var along := i * Road.STEP
		var ends := smoothstep(0.0, 70.0, minf(along, stretch.length - along))
		var sway := 0.0
		var tightest := T.bend_quiet
		var slope := 0.0
		match stretch.kind:
			Kind.SLOT:
				tightest = T.bend_stop
				slope = down * 0.5 * smoothstep(50.0, 78.0, absf(along - stretch.length * 0.5))      # (level past the stop's ground)
			Kind.RAVINE:
				var calm := smoothstep(50.0, 110.0, absf(along - stretch.length * 0.5))
				tightest = lerpf(T.bend_quiet, T.bend_hills, calm)
				sway = 0.5 * sin(phase + along * TAU / 260.0) * calm
				slope = down * calm
			Kind.FLATS:
				tightest = T.bend_flats
				sway = 0.55 * sin(phase + along * TAU / 330.0) * ends
				slope = down + 0.02 * sin(phase * 2.0 + along * TAU / 240.0) * ends
				if stretch.event != &"" and absf(along - stretch.length * 0.5) < 150.0:
					tightest = T.bend_quiet
					sway *= 0.25
					slope *= 0.3
			Kind.HILLS:
				tightest = T.bend_hills
				sway = 0.62 * sin(phase + along * TAU / 290.0) * ends
				slope = down + T.hill_height * TAU / hill * cos(along * TAU / hill) * ends * _calm_near(washes, along)
				slope += _wash_slope(washes, along)
				if along >= pitch and along < pitch + T.pitch_length:
					slope = T.pitch_slope
					sway *= 0.3
					if along - Road.STEP < pitch:
						_pitches.append(Vector2(stretch.from + along - 8.0, stretch.from + along + T.pitch_length + 8.0))
			Kind.CANYON:
				tightest = T.bend_canyon
				sway = 0.9 * sin(phase + along * TAU / (250.0 + 40.0 * sin(phase))) * ends
				slope = down + 0.03 * sin(phase + along * TAU / 190.0) * ends
		var wall := 0.0
		if stretch.kind == Kind.CANYON:
			wall = T.canyon_height * smoothstep(20.0, 110.0, minf(along, stretch.length - along))
		if stretch.kind == Kind.SLOT and absf(along - stretch.length * 0.5) < 54.0:
			_turn_to(0.0, 1.0 / (T.bend_stop * 14.0))       # (straight past a stop: its lanes join the road here)
		else:
			_steer(sway, tightest)
		_step(slope, stretch, wall, wall)


## The mesa road: up its face in hairpins, then along a ledge with rock on one side and nothing on the other.
func _lay_climb(stretch: RoadStretch) -> void:
	var side := 1.0 if _dice.randf() < 0.5 else -1.0
	_climb_side = 1.0 if _dice.randf() < 0.5 else -1.0
	var hairpin := deg_to_rad(_dice.randf_range(168.0, 173.0))
	var leg := T.climb_leg * _dice.randf_range(0.92, 1.08)
	var start := _road.points.size()
	_run(30.0, 0.0, 0.0, stretch)
	_run(PI / 2.0 * 42.0, side / 42.0, 0.03, stretch)
	_run(leg * 0.45, 0.0, T.climb_slope, stretch)
	for i in 2:
		side = -side
		_run(hairpin * T.bend_hairpin, side / T.bend_hairpin, T.hairpin_slope, stretch)
		_run(leg * (1.0 if i < 1 else 0.45), 0.0, T.climb_slope, stretch)
	_run(PI / 2.0 * 34.0, -side / 34.0, 0.05, stretch)
	_run(40.0, 0.0, T.ledge_slope, stretch)
	var ledge := 300.0
	var phase := _dice.randf() * TAU
	for i in roundi(ledge / Road.STEP):
		var along := i * Road.STEP
		var wall := T.ledge_height * smoothstep(0.0, 60.0, minf(along, ledge - along))
		_steer(0.45 * sin(phase + along * TAU / 210.0), T.bend_ledge)
		_step(T.ledge_slope * smoothstep(0.0, 60.0, ledge - along), stretch, wall if _climb_side < 0.0 else 0.0, wall if _climb_side > 0.0 else 0.0)
	stretch.length = (_road.points.size() - start) * Road.STEP


## A length of road with one bend and one slope.
func _run(distance: float, bend: float, slope: float, stretch: RoadStretch) -> void:
	for i in roundi(distance / Road.STEP):
		_turn_to(bend, 0.0036)
		_step(slope, stretch, 0.0, 0.0)


# --- Driving ---

## Steers for the sweep, `sway` radians off it.
func _steer(sway: float, tightest: float) -> void:
	while _target < _sweep.size() - 1 and Vector2(_place.x, _place.z).distance_to(_sweep[_target]) < LOOK_AHEAD:
		_target += 1
	var off := wrapf(_towards(_sweep[_target]) + sway - _heading, -PI, PI)
	_turn_to(clampf(off / 55.0, -1.0 / tightest, 1.0 / tightest), 1.0 / (tightest * 38.0))


func _turn_to(bend: float, quickness: float) -> void:
	_bend = move_toward(_bend, bend, quickness * Road.STEP)


func _step(slope: float, stretch: RoadStretch, wall_left: float, wall_right: float) -> void:
	_road.points.append(_place)
	_road.headings.append(_heading)
	_road.kinds.append(stretch.kind)
	_road.paved.append(1 if stretch.paved else 0)
	_road.walls_left.append(wall_left)
	_road.walls_right.append(wall_right)
	_slope = move_toward(_slope, clampf(slope, -T.steepest, T.steepest), Road.STEP / T.tightest_crest)
	_heading += _bend * Road.STEP
	_place += Vector3(-sin(_heading), _slope, -cos(_heading)) * Road.STEP


func _towards(point: Vector2) -> float:
	return atan2(-(point.x - _place.x), -(point.y - _place.z))


# --- Dry washes: sudden dips across the hills ---

func _washes(stretch: RoadStretch) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if stretch.kind == Kind.HILLS:
		for i in 3:
			out.append(stretch.length * (0.24 + 0.26 * i) + _dice.randf_range(-50.0, 50.0))
	return out


const WASH := 64.0                        ## metres of road from lip to lip

func _wash_slope(washes: PackedFloat32Array, along: float) -> float:
	for wash: float in washes:
		if absf(along - wash) < WASH * 0.5:
			return T.wash_depth * 0.5 * TAU / WASH * sin((along - wash) * TAU / WASH)
	return 0.0


## The big hills lie down round a wash, so that the two don't add up.
func _calm_near(washes: PackedFloat32Array, along: float) -> float:
	var calm := 1.0
	for wash: float in washes:
		calm = minf(calm, smoothstep(WASH * 0.45, WASH * 1.1, absf(along - wash)))
	return calm


# --- Marked places and cuts ---

func _mark_places() -> void:
	for stretch: RoadStretch in _road.stretches:
		var middle := stretch.from + stretch.length * 0.5
		if stretch.slot != &"":
			var stop := RoadSlot.new()
			stop.id = stretch.slot
			stop.metres = middle
			stop.from = middle - T.pad.x * 0.5
			stop.to = middle + T.pad.x * 0.5
			stop.size = T.pad
			var road := _road.at(middle)
			_dice.randf()                      # (it used to choose the side; without it every seed would be another road)
			# always on the right: truck and trailer pull in, park and leave forwards
			var out := Vector3(road.basis.x.x, 0.0, road.basis.x.z).normalized()
			stop.place = Transform3D(Basis.looking_at(out), road.origin + out * (T.pad_gap + T.pad.y * 0.5) + Vector3.DOWN * Road.OVER_LAND)
			_road.stops.append(stop)
		if stretch.event != &"":
			var event := RoadSlot.new()
			event.id = stretch.event
			event.metres = middle
			var half := 150.0
			if stretch.event == &"ravine":
				middle = snappedf(middle, Road.STEP)      # (the road's surface ends exactly where the bridge begins)
				event.metres = middle
				half = T.ravine_gap
				event.size = Vector2(T.ravine_deck, half * 2.0)
				_ravine(middle)
			event.from = middle - half
			event.to = middle + half
			event.place = _road.at(middle)
			_road.events.append(event)


func _ravine(metres: float) -> void:
	var road := _road.at(metres)
	var across := Vector2(road.basis.x.x, road.basis.x.z).normalized()
	var gash := Gash.new()
	gash.depth = T.ravine_depth
	var phase := _dice.randf() * TAU
	for i in range(-52, 53):
		var out := i * 10.0
		var calm := smoothstep(20.0, 160.0, absf(out))
		var bent := (sin(phase + out * TAU / 420.0) - sin(phase)) * 46.0 * calm
		var half := T.ravine_half * (1.0 + calm * (0.35 + 0.3 * sin(phase * 3.0 + out * 0.03))) * (1.0 - smoothstep(400.0, 520.0, absf(out)))
		gash.add(Vector2(road.origin.x, road.origin.z) + across * out + across.orthogonal() * bent, half)
	gash.close()
	_road.gashes.append(gash)


# --- Is it any good ---

func _fits() -> bool:
	var coarse := PackedVector2Array()
	for i in range(0, _road.points.size(), 12):
		var place := Vector2(_road.points[i].x, _road.points[i].z)
		if place.length() > T.reach:
			return false
		coarse.append(place)
	for i in coarse.size():
		for j in range(i + 1, coarse.size()):
			var apart := (j - i) * 12 * Road.STEP
			var kin := _road.kinds[i * 12] == Kind.CLIMB and _road.kinds[j * 12] == Kind.CLIMB
			var by_a_climb := _road.kinds[i * 12] == Kind.CLIMB or _road.kinds[j * 12] == Kind.CLIMB
			var gap := coarse[i].distance_squared_to(coarse[j])
			if apart > (2000.0 if by_a_climb else T.road_apart * 2.6) and gap < T.road_apart * T.road_apart:
				return false
			if apart > 120.0 and gap < (26.0 * 26.0 if kin else 60.0 * 60.0):
				return false
	return _winds() and _cuts_miss_the_road() and _road.stops.all(_is_on_open_ground)


## No straight longer than about 250 m.
func _winds() -> bool:
	var since := 0
	for i in range(8, _road.points.size()):
		since = since + 1 if absf(wrapf(_road.headings[i] - _road.headings[i - 8], -PI, PI)) < 0.012 else 0
		if since * Road.STEP > 270.0:
			return false
	return true


## The road never crosses a cut, but for the bridge.
func _cuts_miss_the_road() -> bool:
	for gash: Gash in _road.gashes:
		for i in range(0, _road.points.size(), 6):
			var place := Vector2(_road.points[i].x, _road.points[i].z)
			if gash.bounds.has_point(place) and gash.outside(place) < 5.0 and absf(i * Road.STEP - _road.slot(&"ravine").metres) > 40.0:
				return false
	return true


func _is_on_open_ground(stop: RoadSlot) -> bool:
	for i in range(0, _road.points.size(), 12):
		if absf(i * Road.STEP - stop.metres) > 200.0 and _road.points[i].distance_to(stop.place.origin) < 90.0:
			return false
	return true
