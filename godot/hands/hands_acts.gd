class_name HandsActs
extends RefCounted
## The local player's buttons -> what his hands do. It only asks; the host decides (Hands.perform).
##   use (E)     takes the thing he looks at; with something in his hands: into a socket, or to a friend
##   reach (RMB) held: grabs something heavy, a friend, a rail, for as long as it is held; light things it picks up
##   punch (LMB) empty: a click shoves, held it winds up a punch. With something: winds up a throw, or works what it is for
##   throw (Q)   a tap puts down; held it winds up a throw, also of what the punch button works

const ANSWER := 0.6                 ## seconds the host has, before he asks again or his arm comes down

var _intent := PlayerIntent.new()    ## what he wants on this step
var aim: HandsAim

var _hands: Hands
var _player: Player
var _tuning := Hands.TUNING
var _winding := &""                 ## the button he winds up with
var _held_for := 0.0
var _had_for := 0.0                 ## seconds he has had what he holds
var _had: Thing = null
var _grabbing := false              ## the reach button has done its work, until it is let go
var _ask_wait := 0.0
var _rail_was := Vector3.INF        ## where he held it one step ago, in the world
var _leaves := 0.0                  ## what he threw is still in his hands for so long, until the host answers
var _wait := 0.0                    ## until his fists are back
var _landing := 0.0                 ## until this blow gets there
var _power := -1.0                  ## of it; below 0: none is on its way


func _init(hands: Hands) -> void:
	_hands = hands
	_player = hands.player
	aim = HandsAim.new(_player)


func step(delta: float) -> void:
	_hands.ledge = _player.local.movement.edge()
	_act(delta)
	_hold_on(delta)


func _act(delta: float) -> void:
	var intent := _player.local.intent
	_intent = intent
	_wait -= delta
	_ask_wait -= delta
	if not _player.can_act():
		_stop()
		return
	var main := _hands.main()
	var thing := main.thing if main != null else null
	_had_for = _had_for + delta if thing == _had else 0.0
	if thing != _had:
		_had = thing
		_leaves = 0.0
		_wind_down()
	if _leaves > 0.0:
		_leaves -= delta
		if _leaves <= 0.0:
			_wind_down()
	if _player.seat == null:
		if intent.use and _player.local.reach.usable() == null:
			_use(thing)
		_reach_out(intent.reach_held)
	else:
		_hands.rail = null
		_hands.reaching = false
	_look_in_the_cab()
	var works := thing.work() if thing != null else ThingDef.Work.NOTHING
	var swings := works == ThingDef.Work.SWING
	_hands.working = works not in [ThingDef.Work.NOTHING, ThingDef.Work.TAKE] and not swings and _intent.punch_held and _had_for > _tuning.tap and _winding == &""
	if _hands.haul.friend != null or _hands.heavy.thing != null:
		_with_big(delta)
	elif thing != null:
		_with_thing(delta, thing, works, swings)
	elif _player.seat == null:
		_with_fists(delta)
	_land(delta)


func _stop() -> void:
	_wind_down()
	_power = -1.0
	_leaves = 0.0
	_hands.working = false
	_hands.reaching = false
	_hands.rail = null
	_grabbing = true                  # (he has to press again)


func _wind_down() -> void:
	_winding = &""
	_held_for = 0.0
	_hands.wind = 0.0


# --- Taking and giving ----------------------------------------------------------------------------------------------------

func _use(thing: Thing) -> void:
	aim.look()
	if thing != null:
		var socket := Socket.before(_player.eyes(), _player.facing(), thing)
		if socket != null and socket.fits(thing):
			_hands.ask(&"put_in", socket)
			return
		if aim.friend != null and aim.friend.can_act():
			_hands.ask(&"give", aim.friend)
			return
	if aim.thing != null and not aim.thing.def.is_heavy() and _hands.hand_for(aim.thing) >= 0:
		_hands.ask(&"pick_up", aim.thing)


## The jar on the dashboard: use takes a pill, instead of getting out. (The radio's knobs come first: they are set before this.)
func _look_in_the_cab() -> void:
	var local := _player.local
	if local.at_hand is ThingUse or local.at_hand is HandReceive:
		local.at_hand = null
	if _player.seat == null or local.at_hand != null:
		return
	local.reach.step()
	local.at_hand = local.reach.usable() as ThingUse
	if local.at_hand == null and _hands.main() != null:
		var friend := aim.beside_him()
		if friend != null and Hands.of(friend) != null and Hands.of(friend).receive.can_use(_player):
			local.at_hand = Hands.of(friend).receive


func _reach_out(held: bool) -> void:
	held = held and not _player.spent       # (his hands are open: no rail, nothing heavy, no friend)
	var big := _hands.haul.friend != null or _hands.heavy.thing != null
	if not held:
		if big and _winding == &"" and _ask_wait <= 0.0:      # (wound up, he throws it, whichever button goes first)
			_hands.ask(&"let_go")
			_ask_wait = ANSWER
		_grabbing = false
		_hands.rail = null
		_hands.reaching = false
		return
	if big:
		_grabbing = true
	if is_instance_valid(_hands.rail):
		_hands.reaching = false             # (he has what he reached for: his other hand comes down)
		if (_hands.rail is Ride and _hands.rail != _player.ride) or _player.eyes().distance_to(_hands.rail.global_transform * _hands.rail_at) > _tuning.rail_reach + 0.6:
			_hands.rail = null
		return
	_hands.reaching = not _hands.has_both_full() and not big and not _grabbing
	if _grabbing or _ask_wait > 0.0:
		return
	aim.look()
	if aim.friend != null and _hands.is_empty():
		_hands.ask(&"haul", aim.friend)
		_ask_wait = ANSWER
	elif aim.thing != null and aim.thing.def.is_heavy() and _hands.is_empty():
		_hands.ask(&"grab", aim.thing)
		_ask_wait = ANSWER
	elif aim.thing != null and not aim.thing.def.is_heavy() and _hands.hand_for(aim.thing) >= 0:
		_hands.ask(&"pick_up", aim.thing)
		_grabbing = true
	elif _player.ride != null and not _hands.has_both_full() and _player.local.reach.touches(_player.ride):
		var at := _player.ride.global_transform.affine_inverse() * _player.local.reach.point
		if at.y > _player.in_frame().origin.y + 0.25 and _player.eyes().distance_to(_player.local.reach.point) < _tuning.rail_reach + 0.4:   # (not the planks)
			_hands.rail = _player.ride
			_hands.rail_at = at
	elif not _hands.has_both_full():
		var found := HandRail.before(_player, _tuning.rail_reach + 0.4)
		if not found.is_empty():
			_hands.rail = found["rail"]
			_hands.rail_at = found["at"]


## Braking doesn't move him, and what he holds on to in the world keeps him from falling.
func _hold_on(delta: float) -> void:
	var rail := _hands.rail if is_instance_valid(_hands.rail) else null
	_hands.rail = rail
	_player.holds_on = rail != null and (rail == _player.ride or rail is not Ride)
	if rail == null or rail is Ride:
		_rail_was = Vector3.INF
		return
	var at := rail.global_transform * _hands.rail_at
	if not _player.on_floor and _rail_was.is_finite():
		_player.pull(HandRail.holds(_player, at, (at - _rail_was) / delta, _tuning.rail_hangs * _player.size))
	_rail_was = at


# --- Winding up -----------------------------------------------------------------------------------------------------------------

## True on the step he lets go of the button; _held_for and wind say how long he had wound up.
func _winds(button: StringName, delta: float, seconds: float) -> bool:
	var pressed := _intent.punch if button == &"punch" else _intent.throw
	var held := _intent.punch_held if button == &"punch" else _intent.throw_held
	if _winding == &"" and pressed:
		_winding = button
		_held_for = 0.0
	if _winding != button:
		return false
	if not held:
		return true
	_held_for += delta
	_hands.wind = clampf((_held_for - _tuning.tap) / seconds, 0.0, 1.0)
	return false


func _with_thing(delta: float, thing: Thing, works: ThingDef.Work, swings: bool) -> void:
	if _leaves > 0.0:
		return
	if _winds(&"throw", delta, _tuning.throw_seconds):
		if _held_for < _tuning.tap:
			_hands.ask(&"put_down", thing)
			_wind_down()
		else:
			_throw(thing)
	elif swings:
		if _winds(&"punch", delta, _tuning.punch_seconds):
			_strike(HandsMotion.Move.SWING, _hands.wind)
	elif works == ThingDef.Work.TAKE:
		if _intent.punch and _had_for > _tuning.tap and _hands.hand_for_one(thing) >= 0:
			_hands.ask(&"take_one", thing)
	elif works == ThingDef.Work.NOTHING and (_had_for > _tuning.tap or _winding != &""):      # (the click that took it doesn't throw it)
		if _winds(&"punch", delta, _tuning.throw_seconds):
			_throw(thing)


func _throw(thing: Thing) -> void:
	_hands.motion.start(HandsMotion.Move.FLING, 1.0, Hands.LEFT if _hands.main().side < 0.0 else Hands.RIGHT)
	_winding = &""
	_leaves = ANSWER
	_hands.ask(&"throw", thing, throw_velocity(thing.def.mass, _tuning.throw_soft, _tuning.throw_hard))


## Something heavy, or a friend: he throws with either button; a tap of throw lets go.
func _with_big(delta: float) -> void:
	for button: StringName in [&"punch", &"throw"]:
		if _winds(button, delta, _tuning.throw_seconds):
			if _held_for < _tuning.tap:
				if button == &"throw":
					_hands.ask(&"let_go")
					_grabbing = true
			elif _hands.haul.friend != null:
				_hands.motion.start(HandsMotion.Move.FLING, HandsMotion.BOTH, Hands.RIGHT)
				_hands.ask(&"fling", null, _aimed(lerpf(_tuning.fling_soft, _tuning.fling_hard, _hands.wind), _tuning.throw_up * 1.4))
				_grabbing = true
			else:
				_hands.motion.start(HandsMotion.Move.FLING, HandsMotion.BOTH, Hands.RIGHT)
				_hands.ask(&"heave", null, _aimed(lerpf(1.5, 5.0, _hands.wind) * clampf(_tuning.drag_mass / _hands.heavy.thing.def.mass, 0.5, 1.3), _tuning.throw_up * 0.7))
				_grabbing = true
			_wind_down()
			return


func throw_velocity(mass: float, soft: float, hard: float) -> Vector3:
	var weight := maxf(_tuning.throw_lightest, sqrt(mass / _tuning.throw_mass))
	return _aimed(lerpf(soft, hard, _hands.wind) / weight, _tuning.throw_up)


## Seen from what he stands on, his own speed included.
func _aimed(speed: float, up: float) -> Vector3:
	return _hands.view().basis * Vector3.FORWARD * speed + Vector3.UP * up + _player.velocity


# --- Fists -------------------------------------------------------------------------------------------------------------------------

func _with_fists(delta: float) -> void:
	if _wait > 0.0 and _winding == &"":
		return
	if _winds(&"punch", delta, _tuning.punch_seconds):
		var power := _hands.wind
		_strike(HandsMotion.Move.PUNCH if power > 0.12 else HandsMotion.Move.SHOVE, power if power > 0.12 else 0.0)


## His own arms go at once; what they meet is looked up when they get there.
func _strike(move: HandsMotion.Move, power: float) -> void:
	_wind_down()
	if _wait > 0.0:
		return
	_wait = _tuning.swing_every if move == HandsMotion.Move.SWING else _tuning.punch_every * (1.0 + power)
	_landing = _tuning.punch_lands
	_power = power
	_hands.motion.start(move, power, Hands.RIGHT)


func _land(delta: float) -> void:
	if _power < 0.0:
		return
	_landing -= delta
	if _landing > 0.0:
		return
	_hands.ask(&"hit", aim.struck(), _hands.view().basis * Vector3.FORWARD * (1.0 + _power))
	_power = -1.0
