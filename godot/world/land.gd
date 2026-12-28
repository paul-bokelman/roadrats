class_name Land
extends RefCounted
## The ground: how high it is and what colour, anywhere, worked out from the road. Safe to ask from several threads.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const NEAR := 128.0                       ## the road shapes the land this far out
const SUNK := 0.32                        ## the ground passes this far under the road, which is a surface of its own

var road: Road
var valley: Valley
var _guide: LandGuide
var _wide := FastNoiseLite.new()
var _dunes := FastNoiseLite.new()
var _tint := FastNoiseLite.new()
var _near: Dictionary[Vector2i, PackedInt32Array] = {}     ## the road's samples near a square of land, for asking one place at a time
var _pads: Array[RoadSlot] = []           ## flat ground: the stops and the finds
var _tracks: Array[Rect2] = []            ## the room each of the road's tracks takes
var _plain := PackedByteArray()           ## by the road's samples: 1 where nothing may stand on the valley's floor
var _clear := PackedVector3Array()        ## the same round places: x, z, how far round
var _fins: Array[PackedVector2Array] = []  ## fins of rock that run out to the road: [where the road is, the way out from it, (nose, how long)]
var _sand_mood := PackedColorArray()      ## the colour of the sand and of the rock, on the valley's map of squares
var _second_mood := PackedColorArray()    ## the sand's second colour there, in patches
var _rock_mood := PackedColorArray()
var _floor_mood := PackedColorArray()     ## what lies on the valley's floor there: r dunes, g rock shelves, b dry washes


## A square of ground: (count + 2) numbers a side, one row more than its corners all round.
class Patch:
	var side: int
	var cell: float
	var from: Vector2                     ## the first number's place
	var heights := PackedFloat32Array()
	var away := PackedFloat32Array()      ## from the road's centre line (NEAR when farther)
	var out := PackedFloat32Array()       ## outside the valley's floor (below zero: on it)
	var track := PackedFloat32Array()     ## 1 on a side track
	var dune := PackedFloat32Array()      ## 1 in a field of dunes
	var wash := PackedFloat32Array()      ## 1 in the bed of a dry wash


func _init(new_road: Road) -> void:
	road = new_road
	_guide = LandGuide.new(road)
	valley = Valley.new(road)
	for noise: FastNoiseLite in [_wide, _dunes, _tint]:
		noise.seed = road.seed_
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_wide.frequency = 1.0 / 900.0
	_dunes.frequency = 1.0 / 210.0
	_dunes.seed += 1
	_tint.frequency = 1.0 / 340.0
	_tint.seed += 2
	_pads.append_array(road.stops)
	_pads.append_array(road.finds())
	for track: PackedVector2Array in road.tracks:
		var room := Rect2(track[0], Vector2.ZERO)
		for point: Vector2 in track:
			room = room.expand(point)
		_tracks.append(room.grow(TRACK + 1.0))
	_plain.resize(road.points.size())
	for i in road.points.size():
		_plain[i] = 1 if road.kinds[i] == RoadStretch.Kind.SLOT or road.kinds[i] == RoadStretch.Kind.CLIMB else 0
	for event: RoadSlot in road.events:
		for i in range(roundi(event.from / Road.STEP) - 20, mini(roundi(event.to / Road.STEP) + 20, road.points.size())):
			_plain[i] = 1
	for find: RoadSlot in road.finds():
		_clear.append(Vector3(find.place.origin.x, find.place.origin.z, road.distance(find.place.origin) + 28.0))
	for squeeze: Vector3 in road.squeezes:
		var at := road.at(squeeze.x)
		var i := roundi(squeeze.x / Road.STEP)
		for side: float in [-1.0, 1.0]:
			if squeeze.y == 0.0 or squeeze.y == side:
				_fins.append(PackedVector2Array([Vector2(at.origin.x, at.origin.z), Vector2(at.basis.x.x, at.basis.x.z).normalized() * side,
						Vector2(squeeze.z + (1.5 if side > 0.0 else 0.0), (road.room_right[i] if side > 0.0 else road.room_left[i]) + 30.0)]))
	_paint_moods()


## How far inside a fin of rock a place is (below zero: outside all of them). A fin is a blade 14 to 20 m thick from the
## valley's wall to its nose near the road; the wall's own profile makes a cliff of it.
func _fin(x: float, z: float) -> float:
	var most := -1000.0
	for fin: PackedVector2Array in _fins:
		var from := Vector2(x, z) - fin[0]
		var out := from.dot(fin[1])
		if out < fin[2].x - 20.0 or out > fin[2].y:
			continue
		var along := absf(from.dot(Vector2(-fin[1].y, fin[1].x)))
		var half := 7.0 + 0.035 * (out - fin[2].x) + 2.5 * _dunes.get_noise_2d(x * 6.0 + 40.0, z * 6.0)
		# (its nose is a step lower than the rest, and here and there a notch is broken out of its top)
		var notch := 3.0 * smoothstep(0.25, 0.5, _dunes.get_noise_2d(x * 4.0 - 300.0, z * 4.0 + 120.0))
		most = maxf(most, minf(minf(half - along, (out - fin[2].x) * 0.8), 1.2 + maxf(out - fin[2].x - 3.0, 0.0) * 0.9 - notch * 0.6))
	return most


## The height of the ground at one place (under the road: of the ground beneath it). Not from several threads at once.
func height(x: float, z: float) -> float:
	return patch(Vector2(x, z), 1.0, 1).heights[0]


## Numbers `cell` metres apart, `side` of them each way, from a corner on.
func patch(from: Vector2, cell: float, side: int) -> Patch:
	var out := Patch.new()
	out.side = side
	out.cell = cell
	out.from = from
	out.heights.resize(side * side)
	out.away.resize(side * side)
	out.out.resize(side * side)
	out.track.resize(side * side)
	out.dune.resize(side * side)
	out.wash.resize(side * side)
	var area := Rect2(from, Vector2.ONE * cell * (side - 1))
	var points := road.points
	var headings := road.headings
	# (the road's samples near enough to matter: eight metres apart)
	var near := road.samples_in(area.grow(NEAR + 32.0), 4) if side > 1 else _near_one(from)
	var count := near.size()
	var near_x := PackedFloat32Array()
	var near_y := PackedFloat32Array()
	var near_z := PackedFloat32Array()
	for i: int in near:
		near_x.append(points[i].x)
		near_y.append(points[i].y)
		near_z.append(points[i].z)
	var last := points.size() - 1
	# (seen and stood on from near, the ground dips only right under the road: no ditch beside it. Coarse squares, far off,
	# need more room, or a corner of them would come up through it)
	var sinks_to := 4.1 if cell <= 4.0 else 4.8 + cell * 1.3
	var sinks_out := 4.65 if cell <= 4.0 else 5.2 + cell * 2.8
	var sink := SUNK + cell * 0.05
	var cuts := road.gashes.filter(func(gash: Gash) -> bool: return gash.bounds.intersects(area.grow(1.0)))
	var pads := _pads.filter(func(pad: RoadSlot) -> bool:
		return area.grow(60.0).has_point(Vector2(pad.place.origin.x, pad.place.origin.z)))
	var tracks: Array[PackedVector2Array] = []
	for k in _tracks.size():
		if _tracks[k].intersects(area):
			tracks.append(road.tracks[k])
	for row in side:
		var z := from.y + row * cell
		for column in side:
			var x := from.x + column * cell
			var sides := valley.read(x, z)
			var wide := _wide.get_noise_2d(x, z)
			var dunes := _dunes.get_noise_2d(x, z)
			var away := NEAR
			var on_floor := 1.0 - smoothstep(-30.0, 20.0, sides.x)
			var land := _guide.height(x, z) + wide * 10.0 + dunes * lerpf(1.5, 4.5, on_floor)
			var bump := 0.0
			# (far from the road the edge of the low land wanders, or it would show the squares it is kept in)
			var low := valley.low(x + 14.0 * _dunes.get_noise_2d(x * 2.2 + 700.0, z * 2.2), z + 14.0 * _dunes.get_noise_2d(x * 2.2, z * 2.2 + 700.0))
			if count > 0:
				var least := INF
				var best := 0
				var sum := 0.0
				var weights := 0.0
				for k in count:
					var dx := near_x[k] - x
					var dz := near_z[k] - z
					var square := dx * dx + dz * dz
					if square < least:
						least = square
						best = k
					# (every part of the road pulls the ground to its own height, the nearest by far the most:
					# between two legs of a climb that makes a cliff)
					var weight := square + 64.0
					weight *= weight
					weight = 1.0 / (weight * weight)
					sum += near_y[k] * weight
					weights += weight
				if least < (NEAR + 4.0) * (NEAR + 4.0):
					var i := near[best]
					var centre := i
					for j in range(maxi(centre - 2, 0), mini(centre + 2, last) + 1):
						var square := (points[j].x - x) * (points[j].x - x) + (points[j].z - z) * (points[j].z - z)
						if square < least:
							least = square
							i = j
					var heading := headings[i]
					var dx := x - points[i].x
					var dz := z - points[i].z
					var along := clampf(-dx * sin(heading) - dz * cos(heading), -1.0, 1.0)
					away = minf(sqrt(maxf(dx * dx + dz * dz - along * along, 0.0)), NEAR)
					var shaped := smoothstep(16.0, NEAR, away)
					# the land: the road's own height beside it, then ever more its own
					land = lerpf(sum / weights + dunes * 1.6 * smoothstep(9.0, 45.0, away), land, shaped)
					var right := dx * cos(heading) - dz * sin(heading)
					if away < 17.0:
						bump = road.swell(i * Road.STEP + along, right)
					# (by the road it is known exactly which side is the drop)
					var this_side := road.rim_right[i] if right > 0.0 else road.rim_left[i]
					low = lerpf(1.0 if this_side < 0.0 else 0.0, low, smoothstep(50.0, 110.0, away))
			# the valley's side: never nearer to the road than a truck's length (the foot of a cliff 9 m from the middle, the lip
			# of a drop 9.5 m). A mesa wall, or a drop to low land
			var edge := sides.x + _crooked(x, z, away)
			if not _fins.is_empty() and edge < 12.0:
				edge = maxf(edge, _fin(x, z))
			edge = minf(edge, away - 9.0)
			var butte := -100.0
			if edge < -44.0 and away > 46.0 and sides.z >= 0.0 and _plain[int(sides.z)] == 0:
				# a butte stands alone on the valley's floor, here and there
				butte = (_wide.get_noise_2d(x * 5.0 + 900.0, z * 5.0) - 0.36) * 330.0 - 4.0
				if butte > -20.0:
					var room := smoothstep(-44.0, -64.0, edge) * smoothstep(46.0, 70.0, away)
					for place: Vector3 in _clear:
						room *= smoothstep(place.z, place.z + 20.0, Vector2(x - place.x, z - place.y).length())
					land += sides.y * 0.62 * _wall(butte, x, z, 1.0) * room
			if edge > -52.0:
				low *= 1.0 - smoothstep(190.0, Valley.PAST_DROP - 4.0, sides.x)
				var up := lerpf(sides.y, Valley.TOP, smoothstep(60.0, Valley.PAST_WALL - 2.0, sides.x)) * _wall(minf(edge, away - 11.0), x, z, smoothstep(8.0, 14.0, away))
				# (the noise that makes a wall crooked can also lay it back into a ramp somebody could scramble up: the cap rock
				# behind it is not crooked, and too steep everywhere. It stands nearer than half the rock between two passes of
				# the road, where the field has no saddle to walk up)
				up += T.valley_cap * smoothstep(30.0, 36.0, sides.x)
				# sand lies in drifts against the foot of the rock
				up += 3.2 * smoothstep(-52.0, -8.0, edge) * (1.0 - smoothstep(-8.0, 0.0, edge)) * (0.55 + 0.45 * _dunes.get_noise_2d(x * 2.6, z * 2.6 + 400.0)) * smoothstep(12.0, 40.0, away)
				land += lerpf(up, -T.valley_drop * smoothstep(0.5, 7.0, edge), low)
			# what lies on the valley's floor, away from the road and from its sides: dunes, shelves of rock, dry washes
			var open := smoothstep(-12.0, -36.0, edge) * smoothstep(14.0, 34.0, away) * (1.0 - smoothstep(-30.0, -8.0, butte))
			var dune := 0.0
			var wash := 0.0
			if open > 0.0:
				for place: Vector3 in _clear:
					open *= smoothstep(place.z, place.z + 20.0, Vector2(x - place.x, z - place.y).length())
				var lies := _mood(_floor_mood, x, z)
				dune = _dune_field(x, z) * lies.r * open
				if dune > 0.0:
					var ridge := 1.0 - absf(_dunes.get_noise_2d(x * 6.0 + 50.0 * dunes, z * 6.0 + 50.0 * wide))
					land += 3.4 * ridge * ridge * dune
				if lies.g > 0.02:
					var level := _wide.get_noise_2d(x * 7.0 + 500.0, z * 7.0) * 5.0
					# (their risers are slopes of sand a truck gets up, not walls: as walls they were rows of square pits)
					land += 1.7 * (floorf(level) + smoothstep(0.15, 0.85, level - floorf(level)) - level * 0.5) * lies.g * open
				if lies.b > 0.02:
					wash = (1.0 - smoothstep(0.0, 0.075, absf(_tint.get_noise_2d(x * 3.0 - 200.0, z * 3.0)))) * lies.b * open
					land -= 1.3 * wash
			for gash: Gash in cuts:
				var outside := gash.outside(Vector2(x, z)) + 1.0 * _dunes.get_noise_2d(x * 5.0, z * 5.0) * smoothstep(8.0, 20.0, away)
				if outside < 1.0:
					var deep := (1.0 - smoothstep(-9.0, 1.0, outside)) * 0.88 + (1.0 - smoothstep(-15.0, -7.0, outside)) * 0.12
					land -= gash.depth * deep
			land -= Road.OVER_LAND * (1.0 - smoothstep(9.0, 18.0, away))
			for pad: RoadSlot in pads:
				var flat := _on_pad(pad, x, z)
				if flat > 0.0:
					land = lerpf(land, pad.place.origin.y, flat)
			land += bump
			if away < sinks_out:
				land -= sink * (1.0 - smoothstep(sinks_to, sinks_out, away))
			var at := row * side + column
			out.heights[at] = land
			out.away[at] = away
			out.out[at] = maxf(edge, butte)
			out.dune[at] = dune
			out.wash[at] = wash
			for track: PackedVector2Array in tracks:
				out.track[at] = maxf(out.track[at], _on_track(track, Vector2(x, z)))
	return out


func _near_one(at: Vector2) -> PackedInt32Array:
	var cell := Vector2i((at / Road.CELL).floor())
	if not _near.has(cell):
		_near[cell] = road.samples_in(Rect2(Vector2(cell) * Road.CELL, Vector2.ONE * Road.CELL).grow(NEAR + 16.0), 4)
	return _near[cell]


const TRACK := 2.4                        ## half the width of a side track's mark in the ground

## How far the valley's side strays from its line: buttresses and bays, and a promontory here and there. (Never a deep bay:
## it would cut through the rock between two parts of the road.)
func _crooked(x: float, z: float, away: float) -> float:
	return 9.0 * _dunes.get_noise_2d(x * 3.0, z * 3.0) + 3.0 * _dunes.get_noise_2d(x * 12.0 + 90.0, z * 12.0) \
			+ 56.0 * maxf(_tint.get_noise_2d(x * 1.5 + 50.0, z * 1.5) - 0.12, 0.0) * smoothstep(30.0, 90.0, away)


## A mesa's side, from 0 at its foot to 1 on top: scree, a cliff, a bench, another cliff, the cap.
func _wall(edge: float, x: float, z: float, scree: float) -> float:
	var shelf := 13.0 + 7.0 * _tint.get_noise_2d(x * 1.3 + 300.0, z * 1.3)
	return 0.07 * smoothstep(-16.0, -2.0, edge) * scree + 0.41 * smoothstep(-2.0, 3.5, edge) + 0.04 * smoothstep(3.5, shelf, edge) \
			+ 0.40 * smoothstep(shelf, shelf + 5.0, edge) + 0.08 * smoothstep(shelf + 5.0, shelf + 30.0, edge)


## Where dunes lie on the flats: 1 in the middle of a field of them.
func _dune_field(x: float, z: float) -> float:
	return smoothstep(0.02, 0.26, _tint.get_noise_2d(x * 2.4 + 33.0, z * 2.4))


## How soft the ground is off the road: 0 firm, more in the dunes. away: from the road's centre line.
func soft(x: float, z: float, away: float) -> float:
	if away < 14.0 or valley.read(x, z).x > -12.0:
		return 0.0
	return 0.6 * _dune_field(x, z) * _mood(_floor_mood, x, z).r * smoothstep(14.0, 34.0, away)


## 1 on a track, 0 beside it.
static func _on_track(track: PackedVector2Array, at: Vector2) -> float:
	var least := INF
	for i in track.size() - 1:
		var along := track[i + 1] - track[i]
		var share := clampf((at - track[i]).dot(along) / along.length_squared(), 0.0, 1.0)
		least = minf(least, at.distance_squared_to(track[i] + along * share))
	return 1.0 - smoothstep(TRACK * 0.4, TRACK, sqrt(least))


func is_on_track(x: float, z: float) -> bool:
	for k in _tracks.size():
		if _tracks[k].has_point(Vector2(x, z)) and _on_track(road.tracks[k], Vector2(x, z)) > 0.3:
			return true
	return false


## (There are no benches in a valley: kept for the scenery, which asks.)
func is_near_edge(_x: float, _z: float) -> bool:
	return false


func bench_edge(_x: float, _z: float) -> Vector2:
	return Vector2.ZERO


## How far from the centre line the foot of a rock wall is there.
func wall_foot(x: float, z: float) -> float:
	return T.canyon_width + 4.0 * _dunes.get_noise_2d(x * 3.0, z * 3.0) + 4.0 * _dunes.get_noise_2d(x, z)


## 1 on a stop's flat ground, 0 well off it.
func _on_pad(stop: RoadSlot, x: float, z: float) -> float:
	var dx := x - stop.place.origin.x
	var dz := z - stop.place.origin.z
	var side := absf(dx * stop.place.basis.x.x + dz * stop.place.basis.x.z) - stop.size.x * 0.5
	var out := absf(dx * stop.place.basis.z.x + dz * stop.place.basis.z.z) - stop.size.y * 0.5
	return 1.0 - smoothstep(0.0, 16.0, Vector2(maxf(side, 0.0), maxf(out, 0.0)).length())


## The colour of the ground. flatness: the normal's y. Alpha: 1 sand, 0 gravel.
func colour(x: float, z: float, flatness: float, away: float, out_there := -100.0, track := 0.0, dune := 0.0, wash := 0.0) -> Color:
	var tint := _tint.get_noise_2d(x, z)
	var mood := _mood(_sand_mood, x, z)
	var out := mood.lerp(_mood(_second_mood, x, z), smoothstep(0.0, 0.5, tint) * 0.7)
	# drifts of pale sand out from the foot of the rock; at its very foot and on its flat parts the rock's own dust, which
	# is what look's rock wears where it lies flat (so no saw's edge shows where the two meet); a mesa's top red and bare
	var rock := _mood(_rock_mood, x, z)
	var dusty := Color(0.95, 0.78, 0.50).lerp(rock * 1.3, 0.35)
	out = out.lerp(Palette.SAND_PALE, 0.5 * smoothstep(-54.0, -30.0, out_there) * (1.0 - smoothstep(-26.0, -12.0, out_there)))
	out = out.lerp(dusty, 0.9 * smoothstep(-13.0, -5.0, out_there))
	out = out.lerp(Palette.SAND_RED, 0.5 * smoothstep(48.0, 80.0, out_there))
	# darker, stonier ground in patches; pale dunes; the bleached bed of a wash
	out = out.lerp(Palette.DIRT, 0.6 * smoothstep(0.1, 0.36, _dunes.get_noise_2d(x * 1.7 + 77.0, z * 1.7)) * (1.0 - dune))
	out = out.lerp(Palette.SAND_PALE, 0.75 * dune)
	out = out.lerp(Color(0.95, 0.86, 0.72), 0.8 * wash)
	out = out.lerp(Palette.SAND_PALE.lerp(Palette.DIRT, 0.3), 0.8 * track)
	var steep := 1.0 - smoothstep(0.70, 0.88, flatness)
	out = out.lerp(dusty.lerp(rock, 0.5), steep)
	var gravel := smoothstep(0.1, 0.5, _tint.get_noise_2d(x * 4.0 + 90.0, z * 4.0)) * 0.6 + 0.25 * (1.0 - smoothstep(6.0, 16.0, away))
	out.a = 1.0 - clampf(maxf(gravel, steep), 0.0, 1.0)
	return out


## The colour of bare rock there: for the faces too steep for sand to lie on. The stretch's rock, a little redder or paler
## in broad patches; the strata are look's (its rock material draws them level), never the mesh's.
func rock_colour(x: float, _y: float, z: float) -> Color:
	var tint := _tint.get_noise_2d(x * 0.7 + 400.0, z * 0.7)
	var out := _mood(_rock_mood, x, z).lerp(Palette.ROCK_RED, 0.3 * smoothstep(0.1, 0.5, tint)).lerp(Palette.ROCK_PALE, 0.25 * smoothstep(0.1, 0.5, -tint))
	out.a = 1.0
	return out


func _mood(moods: PackedColorArray, x: float, z: float) -> Color:
	var on := valley.on_map(x, z)
	var i := int(on.x)
	var j := int(on.y)
	var at := i + j * valley.squares().x
	var wide := valley.squares().x
	return moods[at].lerp(moods[at + 1], on.x - i).lerp(moods[at + wide].lerp(moods[at + wide + 1], on.x - i), on.y - j)


## Every stretch has its own colours; they run into each other over a hundred metres or so.
func _paint_moods() -> void:
	# look's five stretches (Palette, docs/ART.md): the sand, its second colour, the rock
	const LOOKS: Array[Array] = [
		[Palette.SAND_PALE, Palette.SAND_RED, Palette.ROCK_PALE],       # flats
		[Palette.SAND_OCHRE, Palette.SAND_WHITE, Palette.ROCK],         # wash and dunes
		[Palette.SAND_PALE, Palette.SAND, Palette.ROCK_BONE],           # striped hills
		[Palette.SAND_RED, Palette.SAND, Palette.ROCK_RUST],            # canyon, ravine, the climb
		[Palette.SAND_WHITE, Palette.SAND_ROSE, Palette.ROCK_PALE]]     # high mesa: the buyer
	# what lies on the floor by each kind of stretch: dunes, shelves, washes
	const FLOOR: Array[Color] = [Color(1.0, 0.0, 0.4), Color(0.0, 0.0, 0.0), Color(0.0, 0.5, 0.0), Color(0.25, 1.0, 1.0),
			Color(0.0, 0.7, 0.6), Color(0.0, 0.0, 0.5)]
	# which look each stretch has: by its kind; the second flats are the dunes; a stop looks like the road before it
	var looks := PackedInt32Array()
	var flats := 0
	var before := 2
	for stretch: RoadStretch in road.stretches:
		var look := before
		match stretch.kind:
			RoadStretch.Kind.FLATS:
				look = 0 if flats == 0 else 1
				flats += 1
			RoadStretch.Kind.HILLS:
				look = 2
			RoadStretch.Kind.CANYON, RoadStretch.Kind.CLIMB, RoadStretch.Kind.RAVINE:
				look = 3
		if stretch.slot == &"buyer":
			look = 4
		looks.append(look)
		before = look
	var of_sample := PackedInt32Array()
	of_sample.resize(road.points.size())
	for n in road.stretches.size():
		var to := road.stretches[n + 1].from if n + 1 < road.stretches.size() else road.length + Road.STEP
		for i in range(int(road.stretches[n].from / Road.STEP), mini(int(to / Road.STEP), of_sample.size())):
			of_sample[i] = looks[n]
	var size := valley.squares()
	_sand_mood.resize(size.x * size.y)
	_second_mood.resize(size.x * size.y)
	_rock_mood.resize(size.x * size.y)
	_floor_mood.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var which := valley.which(x, y)
			var look: Array = LOOKS[of_sample[which]] if which >= 0 else LOOKS[0]
			_sand_mood[x + y * size.x] = look[0]
			_second_mood[x + y * size.x] = look[1]
			_rock_mood[x + y * size.x] = look[2]
			_floor_mood[x + y * size.x] = FLOOR[road.kinds[which]] if which >= 0 and _plain[which] == 0 else Color(0.0, 0.0, 0.0)
	for pass_ in 3:
		_sand_mood = _evened(_sand_mood, size)
		_second_mood = _evened(_second_mood, size)
		_rock_mood = _evened(_rock_mood, size)
		_floor_mood = _evened(_floor_mood, size)


static func _evened(from: PackedColorArray, size: Vector2i) -> PackedColorArray:
	var out := from.duplicate()
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var at := y * size.x + x
			out[at] = from[at] * 0.2 + (from[at - 1] + from[at + 1] + from[at - size.x] + from[at + size.x]) * 0.2
	return out


func is_on_pad(x: float, z: float) -> bool:
	return _pads.any(func(pad: RoadSlot) -> bool: return _on_pad(pad, x, z) > 0.4)
