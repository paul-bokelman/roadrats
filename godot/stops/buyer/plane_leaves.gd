class_name PlaneLeaves
extends Node3D
## The buyer's plane going: it turns out of where it stands, rolls to the strip in front of the stop, runs along it back up
## the valley (+x, over the road the crew came down: StopsTuning.plane_heads) and climbs away until it is too small to see.
## It moves the stop's node "Plane" (the kit piece, nose to +z). The host starts it (Stop.plane_leaves), every machine flies
## it, a late joiner finds it gone. It runs only while the plane moves.

const TUNING: StopsTuning = preload("res://stops/stops_tuning.tres")
const TURNS := 5.0                   ## metres: how wide it swings out of its place and on to the strip
const NOSE_UP := 0.14                ## radians: the kit's plane sits on its tail wheel; rolling fast, its tail comes up

var going := false

var _stop: Stop
var _plane: Node3D
var _way := Curve3D.new()            ## in the stop's own metres
var _strip_from := 0.0               ## metres along the way: here the strip begins,
var _lifts_at := 0.0                 ## and here its wheels leave the ground
var _along := 0.0
var _speed := 0.0


func _ready() -> void:
	_stop = get_parent() as Stop
	_plane = _stop.get_node_or_null(^"Plane") as Node3D
	set_process(false)
	Net.player_ready.connect(_tell_newcomer)


## Host.
func leave() -> void:
	if Net.is_host() and not going and _plane != null:
		Net.tell_all(self, &"go", [])


# --- On every machine ---------------------------------------------------------------------------------------------------

func go() -> void:
	if going or _plane == null:
		return
	going = true
	for solid: Node in _plane.find_children("*", "CollisionShape3D", true, false):
		(solid as CollisionShape3D).set_deferred(&"disabled", true)
	_way = way_from(_plane.position, _plane.basis.z.normalized())
	_strip_from = _way.get_closest_offset(_way.get_point_position(1))
	_lifts_at = _way.get_closest_offset(_way.get_point_position(2))
	_along = 0.0
	_speed = 0.0
	set_process(true)
	_stop.plane_leaving.emit(_plane)


## The whole way out, in the stop's own metres: from where it stands with its nose that way, on to the strip, along it, up
## and away over the road's side of the valley. Its points: where it stands, on the strip, wheels off, gone.
static func way_from(from: Vector3, nose: Vector3, heads := TUNING.plane_heads, climbs := TUNING.plane_climbs, drifts := TUNING.plane_drifts) -> Curve3D:
	var way := Curve3D.new()
	var along := Vector3.RIGHT * heads
	var on := Vector3(from.x - 2.0 - 8.0 * heads, from.y, TUNING.plane_strip)
	var off := on + along * TUNING.plane_run
	var far := TUNING.plane_gone
	way.add_point(from, Vector3.ZERO, nose * TURNS)
	way.add_point(on, -along * TURNS, along * TURNS)
	way.add_point(off, -along * 4.0, along * 8.0)
	way.add_point(off + along * far + Vector3(0.0, far * climbs, far * drifts), -along * far * 0.5 + Vector3.DOWN * far * climbs * 0.45, Vector3.ZERO)
	return way


## What a late joiner is told, and how it ends: it isn't there any more.
func gone() -> void:
	going = true
	set_process(false)
	if _plane != null:
		_plane.visible = false
	_stop.plane_left.emit()


func _process(delta: float) -> void:
	var most := TUNING.plane_taxi if _along < _strip_from else TUNING.plane_fastest
	_speed = minf(_speed + (TUNING.plane_taxi * 0.8 if _along < _strip_from else TUNING.plane_pulls) * delta, maxf(most, _speed - 6.0 * delta))
	_along += _speed * delta
	if _along >= _way.get_baked_length() - 1.0:
		gone()
		return
	var at := _way.sample_baked(_along, true)
	var ahead := (_way.sample_baked(_along + 1.0, true) - at).normalized()
	var beyond := (_way.sample_baked(_along + 4.0, true) - _way.sample_baked(_along + 3.0, true)).normalized()
	var leans := 0.1 if _along < _lifts_at else 0.45                    # (it leans into its turns, as a fat plane would)
	var rolls := clampf(ahead.cross(beyond).y * 9.0, -leans, leans)
	var tail_up := NOSE_UP * clampf(inverse_lerp(_strip_from, _lifts_at, _along), 0.0, 1.0)
	var bumps := sin(_along * 2.3) * 0.02 * clampf(1.0 - (_along - _lifts_at) / 6.0, 0.0, 1.0)
	_plane.position = at + Vector3.UP * bumps
	_plane.basis = Basis.looking_at(ahead, Vector3.UP, true) * Basis(Vector3.RIGHT, tail_up) * Basis(Vector3.BACK, rolls)


func _tell_newcomer(id: int) -> void:
	if going and Net.is_host():
		Net.tell(id, self, &"gone")
