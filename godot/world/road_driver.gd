class_name RoadDriver
extends Node
## Drives the truck along a run's road by itself, with its own controls: for films and for checking that a road can be
## driven. Careful before bends and over the bridge, and it writes down how it went.

const SIDEWAYS := 4.2                     ## how hard it corners (metres per second per second)
const BRAKES := 3.6
const SEES := 150.0                       ## metres ahead
const AXLES := 4.28

var top := 22.0
var along := 0.0
var strayed := 0.0                        ## the farthest it came from the centre line
var strayed_at := 0.0
var lightest := 1.0                       ## how much of its weight was left on its wheels at the lightest moment
var tipped := false
var times: Dictionary[RoadStretch.Kind, float] = {}

var _truck: Truck
var _road: Road
var _controls := TruckControls.new()
var _fell := 0.0


func setup(truck: Truck, road: Road, from: float) -> void:
	_truck = truck
	_road = road
	along = from
	var place := road.at(from)
	truck.put_at(Transform3D(Basis.looking_at(place.basis.z, Vector3.UP), place.origin + Vector3.UP * 0.1))   # (its nose is +Z)
	truck.script_controls = _controls


func _physics_process(delta: float) -> void:
	var speed := _truck.forward_speed()
	along = _road.nearest(_truck.global_position)
	var out := _road.distance(_truck.global_position)
	if out > strayed:
		strayed = out
		strayed_at = along
	tipped = tipped or _truck.is_tipped()
	var falls := _truck.linear_velocity.y
	lightest = minf(lightest, 1.0 + lerpf(0.0, (falls - _fell) / delta / 14.0, 1.0) if along > 60.0 else 1.0)
	_fell = falls
	times[_road.kind_at(along)] = times.get(_road.kind_at(along), 0.0) + delta
	var to := _truck.global_transform.affine_inverse() * _road.at(along + clampf(speed * 0.55, 6.0, 15.0)).origin
	_controls.steer = clampf(atan2(2.0 * AXLES * -to.x, Vector2(to.x, to.z).length_squared()) / _truck.drive.most_angle(speed), -1.0, 1.0)
	if along > _road.length - 60.0:
		_controls.go = -1.0 if speed > 0.6 else 0.0
		_controls.handbrake = speed <= 0.6
		return
	var off := _may_go() - speed
	_controls.go = 0.0 if off < 0.0 and off > -0.4 else clampf(off * 0.8, -BRAKES / _truck.tuning.brake, 1.0)


func is_there() -> bool:
	return along > _road.length - 62.0 and _truck.forward_speed() < 0.7


## As fast as the bends ahead, the hilltops and the bridge allow.
func _may_go() -> float:
	var most := top
	var metres := 0.0
	while metres < SEES and along + metres < _road.length - 6.0:
		var i := int((along + metres) / Road.STEP)
		var bend := absf(_road.headings[i + 2] - _road.headings[i]) / (2.0 * Road.STEP)
		var room := 2.0 * BRAKES * 0.85 * metres
		if bend > 0.001:
			most = minf(most, sqrt(SIDEWAYS / bend + room))
		if _road.is_over_ravine(along + metres):
			most = minf(most, sqrt(25.0 + room))
		metres += 8.0
	return most
