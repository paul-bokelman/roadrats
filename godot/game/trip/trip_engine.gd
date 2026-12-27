class_name TripEngine
extends Node
## Gas and heat, as the truck feels them: with an empty tank, a boiled engine, or the run over, the pedal does nothing. And
## what the rules want to know of the truck: how hard the engine works, and what it runs into.
## (A bridge: it holds the truck's controls between whoever drives and the engine, on the machine that moves it. With an
## engine switch, a load and a crash signal of the truck's own, it shrinks to a few lines.)

const STANDING := 0.3                ## metres a second

var load_now := 0.0                  ## host: 0 to 1, whoever drives

var _place: TripPlace
var _truck: Truck
var _tuning: TripTuning
var _through := TruckControls.new()  ## what reaches the truck
var _asked: TruckControls = null     ## a script that drives; null: whoever sits in it
var _told_load := 0.0
var _load_wait := 0.0
var _speeds: Array[Vector3] = []     ## its velocity in the last moments
var _worst := 0.0
var _crash_wait := 0.0


func setup(place: TripPlace) -> void:
	_place = place
	_truck = place.truck
	_tuning = place.tuning


func runs() -> bool:
	return _place.run.truck.engine_runs() and not _place.run.is_over()


func _physics_process(delta: float) -> void:
	if _place == null:
		return
	if not _truck.synced.is_mine():
		_let_go()
		return
	if _truck.script_controls != _through:
		_asked = _truck.script_controls
		_truck.script_controls = _through
	_fill_in()
	_measure_load(delta)
	_feel_blows(delta)


func _let_go() -> void:
	if _truck.script_controls == _through:
		_truck.script_controls = _asked
	_speeds.clear()


func _fill_in() -> void:
	_through.clear()
	if _asked != null:
		_through.go = _asked.go
		_through.steer = _asked.steer
		_through.handbrake = _asked.handbrake
	else:
		_truck.seats.fill_in(_through)
		_through.handbrake = _through.handbrake or _truck.handbrake_on
	if _place.run.is_over():
		_through.go = 0.0
		_through.handbrake = true
	elif not runs():
		if _pulls():
			_through.go = 0.0
		_push()


## Whether the pedal means the engine now, not the brakes.
func _pulls() -> bool:
	return _through.go * _truck.forward_speed() >= 0.0 or absf(_truck.forward_speed()) < STANDING


## People behind it (or before it) instead of the engine.
func _push() -> void:
	var strong := _place.push.strength
	if strong == 0 or _through.go != 0.0:
		return
	var many := absi(strong)
	var way := signf(strong)
	var to := _tuning.push_speed + _tuning.push_speed_more * (many - 1)
	var off := to - _truck.forward_speed() * way
	_through.handbrake = false
	_through.go = way * clampf(off * 2.0, 0.0, 1.0) * _tuning.push_pull * many / _truck.tuning.pull


## The share of its pull the engine gives: the pedal, less what its speed leaves none of.
func _measure_load(delta: float) -> void:
	var works := 0.0
	if runs() and _pulls():
		var top := _truck.tuning.top_speed if _through.go >= 0.0 else _truck.tuning.top_reverse
		works = absf(_through.go) * (1.0 - pow(clampf(absf(_truck.forward_speed()) / top, 0.0, 1.0), 3.0))
	_load_wait -= delta
	if Net.is_host():
		load_now = works
	elif _load_wait <= 0.0 and absf(works - _told_load) > _tuning.load_step:
		_told_load = works
		_load_wait = _tuning.load_every
		Net.ask_host(self, &"ask_load", [works])


func ask_load(works: float) -> void:
	if Net.asking == _truck.synced.owned_by() and is_finite(works):
		load_now = clampf(works, 0.0, 1.0)


## Speed that goes faster than any brake takes it.
func _feel_blows(delta: float) -> void:
	_speeds.append(_truck.velocity)
	if _speeds.size() > ceili(_tuning.crash_window / delta):
		_speeds.pop_front()
	_crash_wait -= delta
	var lost := _lost(_speeds[0], _speeds[-1])
	if lost > _tuning.crash_from and _crash_wait <= 0.0:
		_worst = maxf(_worst, lost)
	elif _worst > 0.0:
		_crash_wait = _tuning.crash_wait
		Net.ask_host(self, &"ask_crash", [_worst])
		_worst = 0.0


## What a wall takes off its speed, or the ground off its fall: whichever is more.
static func _lost(was: Vector3, is_now: Vector3) -> float:
	var along := Vector2(was.x, was.z).length() - Vector2(is_now.x, is_now.z).length()
	var fell := minf(is_now.y, 0.0) - was.y
	return maxf(maxf(along, fell), 0.0)


func ask_crash(speed: float) -> void:
	if Net.asking == _truck.synced.owned_by() and is_finite(speed):
		_place.run.hit_truck(clampf(speed, 0.0, _truck.tuning.top_speed * 1.5))


## Placed somewhere by a script: no blow.
func forget() -> void:
	_speeds.clear()
