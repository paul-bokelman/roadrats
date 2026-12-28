class_name RoadTrouble
extends RefCounted
## A length of bad road: what the ground does to the truck there. It is in the solid ground itself (Road.rough, Road.swell).

const KINDS: Array[StringName] = [&"washboard", &"ruts", &"rocks", &"loose_climb", &"sand", &"washout"]
## How fast a careful driver takes each (metres a second).
const SPEEDS: Dictionary[StringName, float] = {&"washboard": 12.0, &"ruts": 9.5, &"rocks": 7.0, &"loose_climb": 14.0, &"sand": 11.0, &"washout": 4.5}

var kind: StringName
var from: float                  ## metres along the road
var to: float
var hard := 0.5                  ## 0 mild to 1 as bad as it gets: grows towards the buyer
var phase := 0.0
## A washout: how wide the ditch is, where it lies (metres), and from where to where across the road (minus = left).
var gap := 0.0
var at := 0.0
var across := Vector2.ZERO
## Rocks: each one's place across and along (x: metres across, y: metres along the road), and how big (z: radius).
var rocks := PackedVector3Array()
## The way past, for a script driver: metres along (x) and metres across to steer for (y), in order.
var way := PackedVector2Array()
var ease := 24.0                 ## metres in which the way leaves the middle and comes back to it
var track := PackedVector2Array() ## a washout right across the road: the way round it on the map, worn by others (it is in road.tracks too)


## How fast to take it.
func speed() -> float:
	match kind:
		&"washboard":
			return SPEEDS[kind] - 3.5 * hard
		&"ruts":
			return SPEEDS[kind] - 3.0 * hard
	return SPEEDS[kind]


## Where to drive, across the road, at so many metres (0: the middle).
func way_at(metres: float) -> float:
	if way.is_empty():
		return 0.0
	if metres <= way[0].x:
		return way[0].y * smoothstep(way[0].x - ease, way[0].x, metres)
	for i in range(1, way.size()):
		if metres <= way[i].x:
			return lerpf(way[i - 1].y, way[i].y, smoothstep(way[i - 1].x, way[i].x, metres))
	return way[-1].y * (1.0 - smoothstep(way[-1].x, way[-1].x + ease, metres))
