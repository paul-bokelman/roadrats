class_name RigDriver
extends Node
## Drives truck and trailer through a stop by RigWay, with the truck's own controls: in, stopped on the mark, out again. For
## trials and films. It writes down how it went.

const CRUISE := 9.0                  ## on the road
const CAREFUL := 4.5                 ## off it: metres a second
const BRAKES := 2.2
const AHEAD := 3.6                   ## metres: what it steers for

enum Leg { IN, PARKED, OUT, DONE }

var leg := Leg.IN
var waits := 2.0                     ## seconds on the mark
var room: Array[float] = [3.0, 3.0]  ## the least beside truck and trailer, both taken at their largest
var beside: Array[String] = ["", ""]
var tilt := 0.0                      ## degrees, the most of either
var tilt_at := Vector3.ZERO          ## and where, in the stop's own metres
var past_mark := 0.0                 ## where the nose stopped, metres beyond the mark
var off_mark := 0.0                  ## and beside it
var gas_off := 0.0                  ## metres along the truck from its gas cap to the pump's hose then, where there is one
var trailer_off := 0.0               ## how far the trailer's middle is from its mark then
var strayed := 0.0                   ## metres from the way, at most
var tipped := false
var reversed := false

var _nose := 0.0
var _truck: Truck
var _trailer: Trailer
var _stop: Stop
var _way: PackedVector2Array
var _at := 0                         ## the point of the way beside the rear axle
var _mark := 0                       ## the one where it is parked
var _controls := TruckControls.new()
var _steps := 0


## Puts the rig on the road before the stop, straight. turn_at: it only turns round in front of it, from this x.
func setup(truck: Truck, trailer: Trailer, stop: Stop, turn_at := INF) -> void:
	_nose = RigWay.nose_of(truck)
	_truck = truck
	_trailer = trailer
	_stop = stop
	_way = RigWay.through(stop) if turn_at == INF else RigWay.turn_round(turn_at)
	_at = int(2.0 / RigWay.STEP)
	var nose := stop.global_transform.affine_inverse() * stop.spot(StopSpot.PARKING).global_position
	_mark = _nearest(Vector2(nose.x + _nose - _axle(), nose.z), 0, _way.size())
	if turn_at != INF:
		leg = Leg.OUT
	truck.script_controls = _controls
	truck.handbrake_on = false
	var ahead := (_way[_at + 1] - _way[_at]).normalized()
	var place := _way[_at] - ahead * _axle()
	truck.put_at(stop.global_transform * Transform3D(Basis.looking_at(Vector3(-ahead.x, 0.0, -ahead.y)), Vector3(place.x, 0.15, place.y)))
	trailer.put_behind(truck)


## Seen from the truck's origin; behind it is less than 0.
func _axle() -> float:
	return _truck.wheel_middles[-1].z


func _physics_process(delta: float) -> void:
	if leg == Leg.DONE:
		return
	var here := _stop.global_transform.affine_inverse() * _truck.global_transform
	var axle3 := here * Vector3(0.0, 0.0, _axle())
	var axle := Vector2(axle3.x, axle3.z)
	_at = _nearest(axle, _at, 24)
	strayed = maxf(strayed, axle.distance_to(_way[_at]))
	var speed := _truck.forward_speed()
	reversed = reversed or speed < -0.5
	_measure()
	var goal2 := _way[mini(_at + int(AHEAD / RigWay.STEP), _way.size() - 1)]
	var to := here.affine_inverse() * Vector3(goal2.x, here.origin.y, goal2.y) - Vector3(0.0, 0.0, _axle())
	var between := _truck.wheel_middles[0].z - _axle()
	_controls.steer = clampf(atan2(2.0 * between * -to.x, Vector2(to.x, to.z).length_squared()) / _truck.drive.most_angle(speed), -1.0, 1.0)
	_controls.handbrake = false
	if leg == Leg.PARKED:
		_controls.go = 0.0
		_controls.handbrake = true
		waits -= delta
		if waits <= 0.0:
			leg = Leg.OUT
		return
	if _at >= _way.size() - 8:
		leg = Leg.DONE
		_controls.go = 0.0
		_controls.handbrake = true
		return
	var most := CRUISE if _way[_at].y > RigWay.ROAD - 1.0 and goal2.y > RigWay.ROAD - 1.0 else CAREFUL
	if leg == Leg.IN:
		var left := (_way[_mark] - axle).dot((_way[_mark + 1] - _way[_mark]).normalized()) if _mark - _at < 40 else INF
		if left < 0.12 or left < 0.6 and speed < 0.15:
			leg = Leg.PARKED
			_parked(here)
			return
		if left < INF:
			most = minf(most, sqrt(2.0 * BRAKES * maxf(left, 0.0)) + 0.1)
		else:
			most = minf(most, sqrt(CAREFUL * CAREFUL + 2.0 * BRAKES * maxf(0.0, _until_bend())))
	_controls.go = clampf((most - speed) * 0.8, -BRAKES * 1.6 / _truck.tuning.brake, 0.7)
	if speed < 0.3 and most < speed:
		_controls.go = 0.0


func _until_bend() -> float:
	for i in range(_at, _way.size()):
		if _way[i].y < RigWay.ROAD - 1.0:
			return (i - _at) * RigWay.STEP
	return INF


func _nearest(to: Vector2, from: int, count: int) -> int:
	var best := from
	for i in range(from, mini(from + count, _way.size())):
		if _way[i].distance_squared_to(to) < _way[best].distance_squared_to(to):
			best = i
	return best


func _parked(here: Transform3D) -> void:
	var out := _stop.global_transform.affine_inverse()
	var nose := (out * _stop.spot(StopSpot.PARKING).global_transform).affine_inverse() * (here * Vector3(0.0, 0.0, _nose))
	past_mark = -nose.z
	off_mark = nose.x
	var hose := _stop.spot(StopSpot.HOSE)
	var cap := _truck.find_child("fuel_filler", true, false) as Node3D
	if hose != null and cap != null:
		var there := _truck.global_transform.affine_inverse()
		gas_off = (there * hose.global_position).z - (there * cap.global_position).z
	var trailer := _stop.spot(StopSpot.TRAILER).global_position - _trailer.global_position
	trailer_off = Vector2(trailer.x, trailer.z).length()


func _measure() -> void:
	for ride: Ride in [_truck, _trailer] as Array[Ride]:
		var leans := rad_to_deg(ride.global_basis.y.angle_to(Vector3.UP))
		if leans > tilt:
			tilt = leans
			tilt_at = _stop.global_transform.affine_inverse() * ride.global_position
		tipped = tipped or ride.is_tipped()
	_steps += 1
	if _steps % 6 != 0:
		return
	for i in 2:
		var ride := (_truck if i == 0 else _trailer) as Ride
		var ahead := Vector3(ride.global_basis.z.x, 0.0, ride.global_basis.z.z).normalized()
		var middle := _axle() + (RigWay.NOSE - RigWay.TAIL) * 0.5 if i == 0 else _trailer.eye.position.z - (RigWay.TRAILER_FROM + RigWay.TRAILER_TO) * 0.5
		var place := ride.global_position + ahead * middle
		place.y = _stop.global_position.y + (RigWay.LOW + RigWay.HIGH) * 0.5
		var what: Array[String] = []
		var free := RigWay.room(_stop, Transform3D(Basis.looking_at(ahead), place), RigWay.size_of(i == 1), room[i], what)
		if free < room[i]:
			room[i] = free
			beside[i] = what[0]
