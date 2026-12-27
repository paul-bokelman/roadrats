class_name Gash
extends RefCounted
## A deep cut in the land: the ravine, the gorge beside the ledge road. Its middle line and how wide it is there.

const MOST_OUT := 6.0            ## the rim strays this much

var points := PackedVector2Array()
var halves := PackedFloat32Array()
var depth: float
var bounds: Rect2                ## of everything it cuts


func add(point: Vector2, half: float) -> void:
	points.append(point)
	halves.append(half)


func close() -> void:
	bounds = Rect2(points[0], Vector2.ZERO)
	for i in points.size():
		bounds = bounds.merge(Rect2(points[i], Vector2.ZERO).grow(halves[i] + MOST_OUT))


## How far outside the rim a place is (inside: below zero).
func outside(at: Vector2) -> float:
	var best := INF
	for i in points.size() - 1:
		var along := points[i + 1] - points[i]
		var share := clampf((at - points[i]).dot(along) / along.length_squared(), 0.0, 1.0)
		best = minf(best, at.distance_to(points[i] + along * share) - lerpf(halves[i], halves[i + 1], share))
	return best
