class_name BridgeStrain
extends RefCounted
## Host: which planks give. A plank is tried when a wheel or a foot comes onto it, not every step: slow and straight they all
## hold, the weak ones give at a brisk pace, and the sound ones too for whoever races, brakes hard or stands across.

const T: EventsTuning = preload("res://events/events_tuning.tres")
const STRIDE := 0.85                        ## metres: somebody running treads on every third plank
const WEAK: Array[String] = ["plank_cracked", "plank_half_l", "plank_half_r", "plank_tin"]

var bears := PackedFloat32Array()           ## by row; 0: there is no plank in it

var _under: Dictionary[int, int] = {}       ## the row under each wheel, by wheel
var _trod: Dictionary[int, float] = {}      ## where each player trod last
var _fell: Dictionary[int, float] = {}      ## how fast he came down
var _braking := 0.0
var _was := 0.0
var _giving: Dictionary[int, float] = {}    ## seconds left, by row


func _init(plan: BridgePlan, with_seed: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = with_seed
	for lying: PackedInt32Array in plan.rows():
		var range_ := T.plank_sound
		var part := plan.parts[lying[0]] if not lying.is_empty() else ""
		if part in WEAK:
			range_ = T.plank_weak
		bears.append(dice.randf_range(range_.x, range_.y) if part != "" else 0.0)


## The rows that give in this step.
func step(delta: float, bridge: Transform3D, truck: Truck, trailer: Trailer) -> PackedInt32Array:
	var into := bridge.affine_inverse()
	var speed := truck.forward_speed()
	_braking = lerpf(_braking, (absf(_was) - absf(speed)) / delta, 1.0 - exp(-delta * 5.0))
	_was = speed
	var more := maxf(_braking - T.brakes_from, 0.0) * T.brake_strain
	if trailer != null and trailer.truck != null:
		more += maxf(truck.global_basis.z.angle_to(trailer.global_basis.z) - 0.3, 0.0) * T.fold_strain
	for ride: Ride in [truck, trailer]:
		if ride == null:
			continue
		for i in ride.wheels.wheels.size():
			var wheel := ride.wheels.wheels[i]
			var at := into * wheel.ground
			var row := BridgePlan.row_at(at.z) if wheel.on_ground and absf(at.x) < BridgeDeck.WIDE * 0.5 and absf(at.y) < 3.0 else -1
			var key := ride.number * 16 + i
			if row != _under.get(key, -1):
				_under[key] = row
				_try(row, T.wheel_strain + T.speed_strain * ride.velocity.length_squared() + more, T.wheel_wait)
	for player: Player in Player.everyone:
		_mind(player, into * player.global_position)
	return _due(delta)


func _mind(player: Player, at: Vector3) -> void:
	var id := player.get_instance_id()
	var on_it := player.ride == null and absf(at.x) < BridgeDeck.WIDE * 0.5 and absf(at.z) < BridgePlan.SPAN * 0.5 and absf(at.y - BridgePlan.height(at.z)) < 0.7
	if not on_it:
		_trod.erase(id)
		_fell.erase(id)
		return
	var falls := -player.true_velocity().y
	var row := BridgePlan.row_at(at.z)
	if not player.on_floor:
		_fell[id] = maxf(falls, _fell.get(id, 0.0))
		return
	if _fell.get(id, 0.0) > 3.0:
		_try(row, T.land_strain, 0.05)
	_fell.erase(id)
	if absf(at.z - _trod.get(id, INF)) < STRIDE:
		return
	_trod[id] = at.z
	if player.running and _try(row, T.run_strain, T.foot_wait):
		_try(row + 1, INF, T.foot_wait + 0.1)       # (one alone leaves no hole that anybody fits through)


func _try(row: int, strain: float, wait: float) -> bool:
	if row < 0 or row >= bears.size() or bears[row] <= 0.0 or bears[row] > strain or _giving.has(row):
		return false
	_giving[row] = wait
	return true


func _due(delta: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for row: int in _giving.keys():
		_giving[row] -= delta
		if _giving[row] <= 0.0:
			_giving.erase(row)
			bears[row] = 0.0
			out.append(row)
	return out
