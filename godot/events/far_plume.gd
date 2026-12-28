class_name FarPlume
extends Node3D
## Now and then somebody drives the other way on the far side of the valley: all that is seen of him is his dust. Only to be
## seen: nothing is sent, every machine has its own, and between two of them nothing here runs. No traffic: nobody ever
## comes nearer than the far side.

const EVERY := Vector2(70.0, 160.0)         ## seconds between two
const AHEAD := 380.0                        ## metres before the truck, along the road, that he comes into being
const DRIVES := 15.0                        ## metres a second, towards the truck and past it
const LASTS := 46.0                         ## seconds
const BESIDE: Array[float] = [125.0, -125.0, 95.0, -95.0, 70.0, -70.0]      ## metres from the road: the farthest that is valley floor
const FLOOR := 16.0                         ## metres over or under the road that still is valley floor
const LOOKS_EVERY := 0.25                   ## seconds between two looks at the ground

var _desert: Desert
var _truck: Truck
var _dust: DustPuff
var _wait := Timer.new()
var _along := 0.0
var _beside := 0.0
var _left := 0.0
var _look := 0.0
var _goes := Vector3.ZERO


func setup(desert: Desert, truck: Truck) -> void:
	name = "FarPlume"
	_desert = desert
	_truck = truck
	_dust = DustPuff.trail(self, 54, Vector3(2.5, 0.5, 2.5), 6.0, 2.4)      # (big and tall: it is to be seen from 400 m, through the haze)
	_dust.lifetime = 9.0
	_dust.emitting = false
	_wait.one_shot = true
	_wait.timeout.connect(pass_by)
	add_child(_wait)
	_wait.start(randf_range(EVERY.x, EVERY.y) * 0.3)
	set_process(false)


## One comes, now; if the valley has room for him there.
func pass_by() -> void:
	if not is_instance_valid(_truck) or not is_instance_valid(_desert):
		return
	var road := _desert.road
	_along = road.nearest(_truck.global_position) + AHEAD
	_beside = 0.0
	for beside: float in BESIDE:
		if _is_floor(_along, beside) and _is_floor(_along - 160.0, beside) and _is_floor(_along - 320.0, beside):
			_beside = beside
			break
	if _beside == 0.0 or _along > road.length - 40.0:
		_wait.start(randf_range(EVERY.x, EVERY.y) * 0.5)
		return
	_left = LASTS
	_look = 0.0
	_dust.global_position = _place()
	_dust.restart()
	_dust.emitting = true
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	_along -= DRIVES * delta
	_look -= delta
	if _look <= 0.0:
		_look = LOOKS_EVERY
		var to := _place()
		_goes = (to - _dust.global_position) / LOOKS_EVERY
		if _left <= 0.0 or _along < 20.0 or not _is_floor(_along, _beside):
			_dust.emitting = false
			set_process(false)
			_wait.start(randf_range(EVERY.x, EVERY.y))
			return
	_dust.global_position += _goes * delta


func _place() -> Vector3:
	var there := _desert.road.at(_along)
	var at := there.origin + there.basis.x * _beside
	return Vector3(at.x, _desert.height(at.x, at.z) + 0.4, at.z)


func _is_floor(along: float, beside: float) -> bool:
	var road := _desert.road
	var there := road.at(clampf(along, 0.0, road.length))
	var at := there.origin + there.basis.x * beside
	return absf(_desert.height(at.x, at.z) - there.origin.y) < FLOOR and road.distance(at) > absf(beside) * 0.7
