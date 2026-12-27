class_name Land
extends RefCounted
## The ground: how high it is and what colour, anywhere, worked out from the road. Safe to ask from several threads.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const NEAR := 128.0                       ## the road shapes the land this far out
const SUNK := 0.32                        ## the ground passes this far under the road, which is a surface of its own

var road: Road
var _guide: LandGuide
var _wide := FastNoiseLite.new()
var _dunes := FastNoiseLite.new()
var _tint := FastNoiseLite.new()


## A square of ground: (count + 2) numbers a side, one row more than its corners all round.
class Patch:
	var side: int
	var cell: float
	var from: Vector2                     ## the first number's place
	var heights := PackedFloat32Array()
	var away := PackedFloat32Array()      ## from the road's centre line (NEAR when farther)


func _init(new_road: Road) -> void:
	road = new_road
	_guide = LandGuide.new(road)
	for noise: FastNoiseLite in [_wide, _dunes, _tint]:
		noise.seed = road.seed_
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_wide.frequency = 1.0 / 900.0
	_dunes.frequency = 1.0 / 210.0
	_dunes.seed += 1
	_tint.frequency = 1.0 / 340.0
	_tint.seed += 2


## The height of the ground at one place (under the road: of the ground beneath it).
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
	var area := Rect2(from, Vector2.ONE * cell * (side - 1))
	var points := road.points
	var headings := road.headings
	# (the road's samples near enough to matter: eight metres apart)
	var near := road.samples_in(area.grow(NEAR + 32.0), 4)
	var count := near.size()
	var near_x := PackedFloat32Array()
	var near_y := PackedFloat32Array()
	var near_z := PackedFloat32Array()
	for i: int in near:
		near_x.append(points[i].x)
		near_y.append(points[i].y)
		near_z.append(points[i].z)
	var last := points.size() - 1
	var sink_to := 5.2 + cell * 1.3
	var sink := SUNK + cell * 0.05
	var cuts := road.gashes.filter(func(gash: Gash) -> bool: return gash.bounds.intersects(area.grow(1.0)))
	var pads := road.stops.filter(func(stop: RoadSlot) -> bool:
		return area.grow(60.0).has_point(Vector2(stop.place.origin.x, stop.place.origin.z)))
	for row in side:
		var z := from.y + row * cell
		for column in side:
			var x := from.x + column * cell
			var height_here := _guide.height(x, z)
			var wide := _wide.get_noise_2d(x, z)
			var dunes := _dunes.get_noise_2d(x, z)
			var away := NEAR
			var land := height_here + wide * 26.0 + dunes * 4.5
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
					var right := dx * cos(heading) - dz * sin(heading)
					away = minf(sqrt(maxf(dx * dx + dz * dz - along * along, 0.0)), NEAR)
					var shaped := smoothstep(16.0, NEAR, away)
					# the land: the road's own height beside it, then ever more its own
					land = lerpf(sum / weights + dunes * 1.6 * smoothstep(9.0, 45.0, away), land, shaped)
					var wall := road.walls_right[i] if right > 0.0 else road.walls_left[i]
					if wall > 0.1:
						var foot := wall_foot(x, z)
						var step := smoothstep(foot, foot + 5.0, away) * 0.55 + smoothstep(foot + 9.0, foot + 15.0, away) * 0.45
						land += wall * step * (0.86 + 0.5 * _dunes.get_noise_2d(x * 1.6 + 500.0, z * 1.6)) * (1.0 - smoothstep(70.0, NEAR, away))
			for gash: Gash in cuts:
				var outside := gash.outside(Vector2(x, z)) + 3.0 * _dunes.get_noise_2d(x * 5.0, z * 5.0) * smoothstep(8.0, 20.0, away)
				if outside < 1.0:
					var deep := (1.0 - smoothstep(-6.0, 0.5, outside)) * 0.85 + (1.0 - smoothstep(-15.0, -5.0, outside)) * 0.15
					land -= gash.depth * deep
			for stop: RoadSlot in pads:
				var flat := _on_pad(stop, x, z)
				if flat > 0.0:
					land = lerpf(land, stop.place.origin.y - 0.06, flat)
			if away < sink_to + 1.5 * cell:
				land -= sink * (1.0 - smoothstep(sink_to - 0.4, sink_to + 1.5 * cell, away))
			out.heights[row * side + column] = land
			out.away[row * side + column] = away
	return out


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
func colour(x: float, z: float, flatness: float, away: float) -> Color:
	var tint := _tint.get_noise_2d(x, z)
	var out := Palette.SAND.lerp(Palette.SAND_RED, smoothstep(0.0, 0.55, tint) * 0.75).lerp(Palette.SAND_PALE, smoothstep(0.05, 0.6, -tint) * 0.6)
	var steep := 1.0 - smoothstep(0.70, 0.88, flatness)
	out = out.lerp(Palette.ROCK, steep)
	var gravel := smoothstep(0.1, 0.5, _tint.get_noise_2d(x * 4.0 + 90.0, z * 4.0)) * 0.6 + 0.25 * (1.0 - smoothstep(6.0, 16.0, away))
	out.a = 1.0 - clampf(gravel, 0.0, 1.0)
	return out


func is_on_pad(x: float, z: float) -> bool:
	return road.stops.any(func(stop: RoadSlot) -> bool: return _on_pad(stop, x, z) > 0.4)
