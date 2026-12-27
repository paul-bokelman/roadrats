class_name ScriptedDriver
extends Node
## Drives the truck round the test track, the same way every time. It uses the truck's own controls and nothing else.

const SIDEWAYS := 4.2               ## how hard it corners (metres per second per second)
const SEES := 160.0                 ## metres ahead

var brakes := 4.0                   ## how hard, before a bend
var top := 25.0
var along := 0.0                    ## where on the loop the truck is
var gone := 0.0                     ## metres since the start
var stop_at := INF                  ## metres gone where it brakes as hard as it can, and stays

var _truck: Truck
var _road: TrackRoad
var _controls := TruckControls.new()


func setup(truck: Truck, road: TrackRoad, from := 0.0) -> void:
	_truck = truck
	_road = road
	along = from
	process_physics_priority = 0
	truck.script_controls = _controls


func let_go() -> void:
	_truck.script_controls = null
	queue_free()


func _physics_process(delta: float) -> void:
	var speed := _truck.forward_speed()
	_find(speed * delta)
	var ahead := clampf(speed * 0.55, 6.0, 15.0)
	var to := _truck.global_transform.affine_inverse() * _road.at(along + ahead)
	var turns := atan2(2.0 * 4.28 * -to.x, Vector2(to.x, to.z).length_squared())
	_controls.steer = clampf(turns / _truck.drive.most_angle(speed), -1.0, 1.0)
	if gone > stop_at:
		_controls.go = -1.0 if speed > 0.6 else 0.0
		_controls.handbrake = speed <= 0.6
		return
	_controls.handbrake = false
	var off := _may_go() - speed
	_controls.go = clampf(off * 0.8, -brakes / _truck.tuning.brake, 1.0)
	if off < 0.0 and off > -0.4:
		_controls.go = 0.0


func _find(moved: float) -> void:
	along += moved
	gone += moved
	var way := _road.way(along)
	along += clampf((_truck.global_position - _road.at(along)).dot(way), -0.5, 0.5)


## As fast as the bends ahead allow.
func _may_go() -> float:
	var most := top
	var metres := 0.0
	while metres < SEES:
		var bend := _road.bend(along + metres)
		if bend > 0.001:
			most = minf(most, sqrt(SIDEWAYS / bend + 2.0 * brakes * 0.85 * metres))
		metres += 8.0
	return most
