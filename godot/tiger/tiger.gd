class_name Tiger
extends Traveller
## The tiger, on every machine. The host decides (TigerCaptive in the cage, TigerHunter out of it) and moves it (TigerMoves);
## the others show what arrives. It is measured from what it is on: the cage it is in, a Ride, or the ground.
##   mood, wants_out, breaks_soon:  the host's Cargo says them, from the rules (RunTiger)
##   offer_meat(what), hit_by(who): anybody's on the host
##   knock, hunts: how somebody is knocked over, and whom it may go for: whoever keeps the crew sets them
## The signals come on the host only.

signal swiped(who: Player)              ## and sent flying
signal killed(who: Player)
signal came_in                          ## all of it is in the cage again, for the meat there
signal ate(what: Node3D)

enum Act { NONE, YAWN, PAW, LUNGE, RAM, ROAR, SWIPE, CROUCH, LEAP, LAND, MAUL, EAT, FLINCH }

const LENGTHS: Dictionary[Act, float] = {
	Act.YAWN: 2.6, Act.PAW: 1.95, Act.LUNGE: 1.4, Act.RAM: 1.05, Act.ROAR: 1.8, Act.SWIPE: 0.95, Act.LAND: 0.42, Act.MAUL: 1.9,
	Act.FLINCH: 0.45,
}                                       ## seconds, as TigerActs plays them. The others end when somebody says so
const AFTER := 5                        ## it moves after the cage it is in
const IN_CAGE := 9                      ## what it is on, for the network: this, or the number of a Ride, or 0

static var TUNING: TigerTuning = preload("res://tiger/tiger_tuning.tres")
static var everyone: Array[Tiger] = []

# --- What the rules say, on the host ---
var mood := RunTiger.Mood.CALM
var wants_out := false
var breaks_soon := false
var knock := func(who: Player, seconds: float, push: Vector3) -> void: who.knock_down(seconds, push)
var hunts := func(_who: Player) -> bool: return true

var cage: TigerCage                          ## set before it is added
var inside := false
var velocity := Vector3.ZERO            ## the three as in_frame(): seen from what it is on
var turning := 0.0
var bend := 0.0                         ## how far its hips are turned against its chest
var watches := Vector3.ZERO             ## seen from what it is on
var temper := 0.0
var lies := false
var low := 0.0
var act := Act.NONE
var acted := 0.0                        ## seconds
var act_side := 1.0
var look: TigerBody
var moves: TigerMoves
var ground: TigerGround

var _acts := 0                          ## counts them, so that the same one twice is two
var _hit := -1                          ## the act whose blow on the cage has been shown
var _captive: TigerCaptive
var _hunter: TigerHunter
var _was_bend := 0.0
var _was_acted := 0.0
var _floor := 0                         ## as the look knows it
var _lay := Quaternion.IDENTITY         ## which side of the cage is its floor, seen from the cage
var _lay_to := Quaternion.IDENTITY
var _news: Array = []

@onready var _rear: AnimatableBody3D = $Rear


static func create(its_cage: TigerCage) -> Tiger:
	var made := (load("res://tiger/tiger.tscn") as PackedScene).instantiate() as Tiger
	made.cage = its_cage
	return made


func _enter_tree() -> void:
	everyone.append(self)


func _exit_tree() -> void:
	everyone.erase(self)


func _ready() -> void:
	body = $Body as CharacterBody3D
	super()
	process_physics_priority = AFTER
	_rear.top_level = true
	look = TigerBody.new()
	add_child(look)
	var synced := Synced.make()
	add_child(synced)
	is_mine = synced.is_mine()
	($Punchable as Punchable).punched.connect(func(by: Node, _way: Vector3) -> void: hit_by(by as Player))
	put_in_cage()
	if is_mine:
		moves = TigerMoves.new(self)
		ground = TigerGround.new(self)
		_captive = TigerCaptive.new(self)
		_hunter = TigerHunter.new(self)


# --- Orders, on the host ------------------------------------------------------------------------------------------------------------------

## Into its cage at once: how a run starts.
func put_in_cage(facing := 1.0) -> void:
	inside = true
	ride = null
	_settle(Transform3D(Basis(Vector3.UP, 0.0 if facing > 0.0 else PI), Vector3(0.0, 0.0, 0.0)))


## Meat it could go for: something loose, or what somebody holds. Say it once; it forgets what is gone.
func offer_meat(what: Node3D) -> void:
	if is_mine and what not in _hunter.meats:
		_hunter.meats.append(what)


## Somebody hit it: he is the one it wants now.
func hit_by(who: Player) -> void:
	if is_mine:
		_hunter.was_hit(who)


## Whether something of it is in the doorway, so that the door can't shut.
func is_in_door() -> bool:
	var at := place_in_cage().origin
	if absf(at.x) > TigerCage.INSIDE.x + 0.4 or at.y > 1.0:
		return false
	var hips := place_in_cage() * Vector3(0.0, 0.0, -0.75).rotated(Vector3.UP, bend)
	var nose := place_in_cage() * Vector3(0.0, 0.0, 0.7)
	var most := maxf(maxf(at.z, hips.z), nose.z)
	var least := minf(minf(at.z, hips.z), nose.z)
	return most > TigerCage.DOOR_AT and least < TigerCage.DOOR_AT + 0.3


func does(what: Act, side := 1.0) -> void:
	act = what
	acted = 0.0
	act_side = side
	_acts += 1


## All of it is in the cage again, for this.
func is_in_again(meal: Node3D) -> void:
	_captive.comes_in(meal)
	came_in.emit()


## Meat has landed in the cage with it.
func smells(meal: Node3D) -> void:
	_captive.smells(meal)


static func length_of(what: Act) -> float:
	match what:
		Act.LEAP: return TUNING.leap_seconds + 0.05
		Act.CROUCH: return TUNING.crouch_seconds
	return LENGTHS.get(what, INF)


## Whether it is busy with something that has an end.
func is_busy() -> bool:
	return act != Act.NONE


# --- What it is on ---------------------------------------------------------------------------------------------------------------------------

func frame() -> Transform3D:
	return cage.global_transform * lay() if inside else super()


func shown_frame() -> Transform3D:
	if inside:
		return cage.shown_transform() * lay()
	return ride.shown_transform() if ride != null else Transform3D.IDENTITY


func shown_transform() -> Transform3D:
	return _slip.on(shown_frame() * _before.interpolate_with(_now, Engine.get_physics_interpolation_fraction()))


func place_in_cage() -> Transform3D:
	return in_frame() if inside else cage.global_transform.affine_inverse() * place()


## The side of the cage that is down, as a floor. It lies on a wall when the cage does.
func lay() -> Transform3D:
	var down := _lay * Vector3.DOWN
	var far := TigerCage.MIDDLE_UP - TigerCage.FLOOR if absf(down.y) > absf(down.x) else TigerCage.INSIDE.x
	return Transform3D(Basis(_lay), Vector3(0.0, TigerCage.MIDDLE_UP, 0.0) + down * far)


func _find_floor(delta: float) -> void:
	var up := cage.global_basis.inverse() * Vector3.UP
	var side := Vector2(up.x, up.y)
	var now_up := _lay_to * Vector3.UP
	if side.length() > 0.5 and absf(Vector2(now_up.x, now_up.y).angle_to(side)) > PI * 0.3:
		_lay_to = Quaternion(Vector3.BACK, roundf(atan2(-side.x, side.y) / (PI * 0.5)) * PI * 0.5)
	if _lay != _lay_to:
		_lay = _lay.slerp(_lay_to, 1.0 - exp(-9.0 * delta)) if _lay.angle_to(_lay_to) > 0.01 else _lay_to


## Out of the cage onto what that is on, or back in. Neither where it is nor how it goes changes.
func change_cage(into: bool) -> void:
	var old := frame()
	inside = into
	ride = null if into else cage.ride
	_onto_new_frame(old)
	if not into:
		_hunter.comes_out()


func change_to(onto: Ride) -> void:
	if not inside and onto == ride:
		return
	var old := frame()
	inside = false
	ride = onto
	_onto_new_frame(old)


func _onto_new_frame(old: Transform3D) -> void:
	var by := frame().affine_inverse() * old
	var turned := by.basis.get_euler().y
	_before = _upright(by * _before)
	_now = _upright(by * _now)
	velocity = by.basis * velocity
	watches = by * watches
	if moves != null:
		moves.turned(turned)
	_set_body(_now)


## Placed, on its own machine.
func _settle(at: Transform3D) -> void:
	_slip.stop()
	_now = at
	_before = at
	velocity = Vector3.ZERO
	bend = 0.0
	if moves != null:
		moves.placed()
	_set_body(at)
	global_transform = _really()


func put_at(at: Transform3D, _speed := Vector3.ZERO) -> void:
	inside = false
	ride = null
	_settle(at)


func put_on(onto: Ride, at: Transform3D) -> void:
	inside = false
	ride = onto
	_settle(at)


static func _upright(at: Transform3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(at.basis.z.x, at.basis.z.z)), at.origin)


func _own_velocity() -> Vector3:
	return velocity


func _really_at(at: Transform3D) -> Transform3D:
	return frame() * at


## Its solid body: where the solid cage is, on the still copy of a Ride, or in the world.
func _set_body(at: Transform3D) -> void:
	if inside:
		body.global_transform = Transform3D(Basis.IDENTITY, cage.solid.global_transform * lay() * at.origin)
	else:
		super(at)


func true_velocity() -> Vector3:
	if not inside:
		return super()
	return cage.true_velocity() + cage.global_basis * velocity


# --- Every step ------------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_was_bend = bend
	_was_acted = acted
	begin_step()
	if inside:
		_find_floor(delta)
	if is_mine:
		_run_act(delta)
		if inside:
			_captive.step(delta)
		else:
			_hunter.step(delta)
	elif not _news.is_empty():
		_show(_news)
		_news = []
	_strike_cage()
	_set_body(_now)
	_slip.step(delta)
	global_transform = _slip.on(_really())
	_mind_solid()


func _run_act(delta: float) -> void:
	if act == Act.NONE:
		return
	acted += delta
	if acted >= length_of(act):
		act = Act.NONE


## TigerMoves has worked out where it is now.
func moved(to: Transform3D, how_fast: Vector3, turns: float, bent: float) -> void:
	_now = to
	velocity = how_fast
	turning = turns
	bend = bent


## Every machine sees it hit the bars by itself.
func _strike_cage() -> void:
	if _hit == _acts or not inside:
		return
	if act == Act.LUNGE and acted >= TUNING.lunge_hits:
		_hit = _acts
		cage.strike(lay().basis * (_now.basis * Vector3(act_side, 0.0, 0.0)))
	elif act == Act.RAM and acted >= TUNING.ram_hits:
		_hit = _acts
		cage.strike(lay().basis * (_now.basis * Vector3(0.0, 0.0, 1.0)))


## In the cage the cage is what is solid. Out of it, two rounds: its chest and its hips.
func _mind_solid() -> void:
	var on := Layers.ANIMALS if not inside else 0
	(body as CharacterBody3D).collision_layer = on
	_rear.collision_layer = on
	_rear.global_position = body.global_position + _now.basis * Vector3(0.0, 0.0, -0.62).rotated(Vector3.UP, bend)


func _process(delta: float) -> void:
	var number := _on_number()
	look.stand_on(shown_frame(), number != _floor)
	_floor = number
	var part := Engine.get_physics_interpolation_fraction()
	look.watches = watches
	look.temper = temper
	look.lies = lies
	look.low = low
	look.in_air = act == Act.LEAP
	look.room = Vector3(TigerCage.INSIDE.x, TigerCage.INSIDE.y, TigerCage.INSIDE.z) if inside else Vector3.ZERO
	look.room_open = cage.door_open
	look.curl = lerpf(look.curl, (1.0 if bend <= 0.05 else -1.0) if inside else 0.0, 1.0 - exp(-3.0 * delta))
	var seen := shown_frame().affine_inverse() * shown_transform()
	look.pose(seen, velocity, turning, lerp_angle(_was_bend, bend, part), act, lerpf(_was_acted, acted, part) if acted >= _was_acted else acted, act_side, delta)


# --- The network --------------------------------------------------------------------------------------------------------------------------------

func _on_number() -> int:
	return IN_CAGE if inside else ride.number if ride != null else 0


func net_state() -> Array:
	return [_on_number(), _now.origin, velocity, _now.basis.get_rotation_quaternion(), bend, watches, temper, low, lies, act, _acts, acted, act_side, turning]


func net_apply(state: Array) -> void:
	_news = state


func _show(state: Array) -> void:
	var number := state[0] as int
	var at := Transform3D(Basis(state[3] as Quaternion), state[1] as Vector3)
	if number != _on_number() and _known:
		var seen := _slip.on(_really())
		_take_floor(number)
		_before = at
		_slip.begin(seen, _really_at(at))
	elif not _known:
		_known = true
		_take_floor(number)
		_before = at
	_now = at
	velocity = state[2]
	bend = state[4]
	watches = state[5]
	temper = state[6]
	low = state[7]
	lies = state[8]
	act = state[9] as Act
	if _acts != state[10]:
		_acts = state[10]
		_was_acted = 0.0
	acted = state[11]
	act_side = state[12]
	turning = state[13]


func _take_floor(number: int) -> void:
	inside = number == IN_CAGE
	ride = null if inside or number == 0 else Ride.numbered(number)


## What it does runs on by the clock: between two states of different acts the old one goes on until the new one began.
func net_between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	if a[0] != b[0]:
		return a if amount < 1.0 else b
	var out := StateBuffer.blend_plain(a, b, amount, Net.TUNING.snap_distance)
	out[4] = lerp_angle(a[4] as float, b[4] as float, amount)
	var before_b := (1.0 - amount) * seconds
	if a[10] == b[10] and a[9] == b[9]:
		out[11] = lerpf(a[11] as float, b[11] as float, amount)
	else:
		var newer := (b[11] as float) >= before_b
		var from := b if newer else a
		for i: int in [9, 10, 12]:
			out[i] = from[i]
		out[11] = (b[11] as float) - before_b if newer else (a[11] as float) + amount * seconds
	return out


func net_after(last: Array, seconds: float) -> Array:
	var out := super(last, seconds)
	out[11] = (last[11] as float) + seconds
	return out
