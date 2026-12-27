class_name LandGuide
extends RefCounted
## How high the land lies in broad strokes: at the road's height where the road is, and evening out smoothly between its
## parts and away from it. Worked out once per road; reading it is quick.

const HALF := 6144.0                      ## the land reaches this far from the origin, each way
const COARSE := 64.0                      ## metres between the numbers it is worked out from
const FINE := 16.0                        ## and those it is read from

var _side: int
var _heights: PackedFloat32Array


func _init(road: Road) -> void:
	var count := int(HALF * 2.0 / COARSE)
	var sums := PackedFloat32Array()
	var weights := PackedFloat32Array()
	sums.resize(count * count)
	weights.resize(count * count)
	for i in range(0, road.points.size(), 4):
		var point := road.points[i]
		var cell := int((point.x + HALF) / COARSE) + int((point.z + HALF) / COARSE) * count
		sums[cell] += point.y
		weights[cell] += 1.0
		# (the land a canyon is cut into stands as high as its walls, a good way out)
		for side: float in [-1.0, 1.0]:
			var wall := road.walls_right[i] if side > 0.0 else road.walls_left[i]
			if wall > 5.0 and road.kinds[i] == RoadStretch.Kind.CANYON:
				for out: float in [150.0, 210.0, 270.0]:
					var there := point + Vector3(cos(road.headings[i]), 0.0, -sin(road.headings[i])) * side * out
					cell = int((there.x + HALF) / COARSE) + int((there.z + HALF) / COARSE) * count
					sums[cell] += point.y + wall * 0.95
					weights[cell] += 1.0
	var coarse := _smooth(_smooth(_filled(sums, weights, count), count), count)
	var picture := Image.create_from_data(count, count, false, Image.FORMAT_RF, coarse.to_byte_array())
	_side = int(HALF * 2.0 / FINE)
	picture.resize(_side, _side, Image.INTERPOLATE_CUBIC)
	_heights = picture.get_data().to_float32_array()


func height(x: float, z: float) -> float:
	var u := clampf((x + HALF) / FINE - 0.5, 0.0, _side - 1.001)
	var v := clampf((z + HALF) / FINE - 0.5, 0.0, _side - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var at := i + j * _side
	return (_heights[at] * (1.0 - u) + _heights[at + 1] * u) * (1.0 - v) + (_heights[at + _side] * (1.0 - u) + _heights[at + _side + 1] * u) * v


## Fills the holes from ever coarser copies.
static func _filled(sums: PackedFloat32Array, weights: PackedFloat32Array, side: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(side * side)
	if side <= 3:
		var sum := 0.0
		var weight := 0.0
		for i in sums.size():
			sum += sums[i]
			weight += weights[i]
		out.fill(sum / maxf(weight, 0.001))
		return out
	var half := side / 2
	var half_sums := PackedFloat32Array()
	var half_weights := PackedFloat32Array()
	half_sums.resize(half * half)
	half_weights.resize(half * half)
	for y in side:
		for x in side:
			var weight := weights[x + y * side]
			if weight > 0.0:
				var share := minf(1.0, 1.0 / weight)
				half_sums[x / 2 + y / 2 * half] += sums[x + y * side] * share
				half_weights[x / 2 + y / 2 * half] += weight * share
	var below := _smooth(_filled(half_sums, half_weights, half), half)
	for y in side:
		for x in side:
			var i := x + y * side
			out[i] = sums[i] / weights[i] if weights[i] > 0.0 else below[x / 2 + y / 2 * half]
	return out


static func _smooth(from: PackedFloat32Array, side: int) -> PackedFloat32Array:
	var out := from.duplicate()
	for y in side:
		var up := maxi(y - 1, 0) * side
		var here := y * side
		var down := mini(y + 1, side - 1) * side
		for x in side:
			var left := maxi(x - 1, 0)
			var right := mini(x + 1, side - 1)
			out[here + x] = from[here + x] * 0.25 + (from[here + left] + from[here + right] + from[up + x] + from[down + x]) * 0.125 \
					+ (from[up + left] + from[up + right] + from[down + left] + from[down + right]) * 0.0625
	return out
