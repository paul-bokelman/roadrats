class_name HandsMotion
extends RefCounted
## Where his arms are, every picture, on every machine: his palms on what he holds, his fists, a hand held out. It tells the
## Figure (reach, close_hand, let_go), whose arms do the rest; what nobody asks of them hangs and swings by itself.
## The poses are seen from his eyes: x to his right, y up, z towards him, for the right hand; the left one is its mirror.

enum Move { NONE, SHOVE, PUNCH, SWING, FLING }

const BOTH := 2.0                   ## as the power of a FLING: with both hands
const SECONDS: Dictionary[Move, float] = {Move.NONE: 0.0, Move.SHOVE: 0.34, Move.PUNCH: 0.42, Move.SWING: 0.5, Move.FLING: 0.34}
const GUARD_SECONDS := 0.8          ## his fists stay up for so long after a punch
const TAKES := 0.12                 ## seconds from one pose to the next
const OUT := 0.34                   ## of a punch: his fist is there

## Each: where the palm is, which way the fingers go, which way the back of the hand faces.
const GUARD: Array[Vector3] = [Vector3(0.24, -0.28, -0.42), Vector3(-0.35, 0.25, -0.90), Vector3(0.35, 0.90, 0.10)]
const COCKED: Array[Vector3] = [Vector3(0.34, -0.20, -0.20), Vector3(-0.25, 0.30, -0.92), Vector3(0.40, 0.90, 0.15)]
const STRUCK: Array[Vector3] = [Vector3(0.05, -0.12, -0.86), Vector3(-0.15, -0.10, -1.00), Vector3(0.25, 0.95, -0.10)]
const PUSHED: Array[Vector3] = [Vector3(0.13, -0.18, -0.80), Vector3(-0.10, 0.95, -0.20), Vector3(0.05, 0.20, 0.95)]
const READY: Array[Vector3] = [Vector3(0.18, -0.26, -0.42), Vector3(-0.10, 0.90, -0.35), Vector3(0.10, 0.35, 0.90)]
const REACHING: Array[Vector3] = [Vector3(0.18, -0.20, -0.68), Vector3(-0.12, 0.25, -0.95), Vector3(0.45, 0.85, 0.20)]
const FLUNG: Array[Vector3] = [Vector3(0.16, -0.12, -0.72), Vector3(-0.12, 0.30, -0.95), Vector3(0.20, 0.95, 0.25)]

const SPRING := 150.0
const DAMP := 16.0
const SWAY_MOST := 0.05             ## metres what he holds stays behind his view
const SHAKE := 0.006
const LEDGE_BELOW := 0.75           ## metres an edge is under his eyes when his hands leave it
const LEDGE_APART := 0.2            ## metres from the middle to each hand, on an edge he pulls himself over
const RAIL_CHANGES := 0.14          ## metres a rail is to one side of him before the hand of that side takes it
const TIRED_SHAKE := 0.015          ## metres his hands shake with nothing left in him
const SLIPS_FROM := 0.4             ## how spent he is (Player.tired) when his fingers begin to slip
const SLIP_EVERY := Vector2(2.2, 0.8)     ## seconds from one slip to the next: at first, at the end
const SLIP_DROPS := 0.075           ## metres what he holds sinks in his hands as they open
const SLIP_OPENS := 1.3             ## and how much wider than it his fingers are then

var from_outside := false           ## a film looks at the local player as his friends do

var _hands: Hands
var _move := Move.NONE
var _since := INF
var _power := 0.0
var _side := 1                      ## which hand did it
var _time := 0.0
var _off := Vector3.ZERO            ## how far what he holds is behind his view
var _off_speed := Vector3.ZERO
var _turn_was := Vector2.ZERO
var _speed_was := Vector3.ZERO
var _doing: Array[StringName] = [&"", &""]
var _doing_for: Array[float] = [0.0, 0.0]
var _rail_side := Hands.RIGHT       ## the hand he has on the rail
var _slip_part := 0.0               ## 0 to 1 over one slip of his fingers
var _was: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]     ## in view
var _now: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]


func _init(hands: Hands) -> void:
	_hands = hands


func start(move: Move, power: float, side: int) -> void:
	_move = move
	_power = power
	_side = side
	_since = 0.0


static func figure_of(player: Player) -> Figure:
	var look := player.look as PlayerFigure if is_instance_valid(player) else null
	return look.figure if look != null else null


func figure() -> Figure:
	return figure_of(_hands.player)


## His view as it is drawn: his own camera, or before a friend's chest (Hands.view_shown).
func seen_from() -> Transform3D:
	var player := _hands.player
	if player.local != null and not from_outside:
		return player.local.view.global_transform.orthonormalized()
	var at := player.shown_transform()
	var tall := player.eye_height() * (Figure.TUNING.eye_height / player.tuning.eye_height if figure() != null else 1.0)
	var way := Basis(Vector3.UP, player.yaw)
	var frame := player.ride.shown_transform().basis if player.ride != null else Basis.IDENTITY
	return Transform3D(frame * way * Basis(Vector3.RIGHT, clampf(player.pitch, -0.7, 0.9)), at.origin + frame * (Vector3.UP * tall + way * Vector3.FORWARD * Hands.FORWARD * player.size))


# --- Every picture --------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	_time += delta
	_since += delta
	var worn := smoothstep(SLIPS_FROM, 1.0, _hands.player.tired())
	_slip_part = fposmod(_slip_part + delta / lerpf(SLIP_EVERY.x, SLIP_EVERY.y, worn), 1.0) if worn > 0.0 else 0.0
	if _move != Move.NONE and _since > SECONDS[_move] + (GUARD_SECONDS if _move == Move.PUNCH else 0.0):
		_move = Move.NONE
	var view := _hands.view_shown()
	var sway := _sway(delta)
	var main := _hands.main()
	if main != null:
		main.swung = _swing(main.thing)
	var shown: Dictionary[HandsHold, Transform3D] = {}
	for hold: HandsHold in _hands.holds:
		if hold.thing != null:
			shown[hold] = hold.show(view, sway)
	var body := figure()
	if body == null:
		return
	body.drinks = maxf(_hands.holds[0].sips(), _hands.holds[1].sips())
	body.holds_on = is_instance_valid(_hands.rail) and _hands.player.on_floor
	for side in 2:
		_place(body, side, view, shown, delta)


func _place(body: Figure, side: int, view: Transform3D, shown: Dictionary[HandsHold, Transform3D], delta: float) -> void:
	var out := 1.0 if side == Hands.RIGHT else -1.0
	var doing := &""
	var to := Transform3D.IDENTITY
	var closed := 0.3
	var thick := -1.0                       # metres across what his fingers go round. Below 0: they are shut as far as `closed`
	var palm: HoldPose.Palm = null
	if _hands.player.down:
		body.let_go(side)
		_doing[side] = &""
		return
	var slips := slips()
	for hold: HandsHold in shown:
		var mine := hold.grip.palm(out)
		if mine != null and (not hold.grip.one or hold.side == out):
			doing = &"hold"
			palm = mine.seen_from(shown[hold])
			closed = 0.35
			thick = hold.grip.thick * (1.0 + slips * SLIP_OPENS) + slips * 0.02
	var edge := _hands.ledge
	var frame := _hands.player.ride.shown_transform() if _hands.player.ride != null else Transform3D.IDENTITY
	if doing == &"" and edge.is_finite() and view.origin.y - (frame * edge).y < LEDGE_BELOW * _hands.player.size:     # (he pulls himself up: both hands on the edge, and they stay there as far as his arms go)
		var ahead := (view.basis * Vector3.FORWARD).slide(frame.basis.y).normalized()
		palm = HoldPose.Palm.new(frame * edge + ahead.cross(frame.basis.y) * out * LEDGE_APART * _hands.player.size, ahead - frame.basis.y * 0.3, frame.basis.y)
		doing = &"ledge"
		closed = 0.55
	if doing == &"" and _hands.heavy.thing != null:
		palm = _hands.heavy.palm(side)
		doing = &"heavy" if palm != null else &""
	if doing == &"" and _hands.haul.friend != null and (side == Hands.RIGHT or _hands.haul.friend.can_be_carried()):
		var at := _hands.haul.grip(view.origin) + view.basis.x * out * _hands.haul.apart()
		var way := (at - view * Vector3(0.3 * out, -0.4, 0.0)).normalized()
		palm = HoldPose.Palm.new(at, way, view.basis * Vector3(0.35 * out, 0.9, 0.2))
		doing = &"haul"
		closed = 0.75
		if _hands.haul.friend.floating:
			thick = HandsHaul.ANKLE
	if doing == &"" and is_instance_valid(_hands.rail) and side == _rail_hand():
		var on := HandRail.shown(_hands.rail)
		palm = HoldPose.Palm.new(on * _hands.rail_at + (view.basis.z * 0.1 - on.basis.y * 0.07) * slips, view.basis * Vector3(-0.2 * out, -0.1 + 0.9 * slips, -1.0), on.basis.y)
		doing = &"rail"
		closed = lerpf(0.7, 0.05, slips)
	if palm != null:
		to = view.affine_inverse() * palm.pose()
		if doing != &"hold":                # (what he holds shakes with his hands: _sway)
			to.origin += _tremble()
		if doing == &"heavy" or doing == &"haul":
			closed = lerpf(closed, 0.15, slips)
	else:
		var free := _free(side)
		if free.is_empty():
			body.let_go(side)
			_doing[side] = &""
			return
		doing = free[0]
		closed = free[2]
		to = _posed(free[1] as Array[Vector3], out)
	if doing != _doing[side]:
		_was[side] = _now[side] if _doing[side] != &"" else to
		_doing[side] = doing
		_doing_for[side] = 0.0
	_doing_for[side] += delta
	var takes := TAKES * (0.5 if doing == &"ledge" else 1.0)
	_now[side] = to if _doing_for[side] >= takes else _was[side].interpolate_with(to, smoothstep(0.0, 1.0, _doing_for[side] / takes))
	body.reach(side as Figure.Hand, view * _now[side], doing == &"ledge" or doing == &"rail" and not _hands.player.on_floor)
	if thick >= 0.0:
		body.grip(side as Figure.Hand, thick)
	else:
		body.close_hand(side as Figure.Hand, closed)


func _free_hand() -> int:
	return Hands.RIGHT if _hands.holds[Hands.RIGHT].thing == null else Hands.LEFT


## The hand that is on the rail: with both free, the one on its side, so he can turn round and look at his friends while he
## holds on. It changes over only when the rail is well past his middle.
func _rail_hand() -> int:
	if _hands.holds[Hands.RIGHT].thing != null or _hands.holds[Hands.LEFT].thing != null:
		return _free_hand()
	var player := _hands.player
	var off := player.frame().affine_inverse() * (_hands.rail.global_transform * _hands.rail_at) - player.in_frame().origin
	var aside := (Basis(Vector3.UP, -player.yaw) * off).x          # (to his right)
	if absf(aside) > RAIL_CHANGES:
		_rail_side = Hands.RIGHT if aside > 0.0 else Hands.LEFT
	return _rail_side


## A hand with nothing in it: [what it does, its pose, how far it is shut]. Empty: it hangs.
func _free(side: int) -> Array:
	var wind := _hands.wind
	var part := _since / SECONDS[_move] if _move != Move.NONE else 1.0
	if _move == Move.FLING and (side == _side or _hands.main() == null and _power > 1.0):
		return [&"fling", _between(READY, FLUNG, 1.0 - smoothstep(0.5, 1.0, part)), 0.1]
	if _move == Move.SHOVE:
		return [&"shove", _between(READY, PUSHED, _there_and_back(part)), 0.05]
	if _hands.main() != null or _hands.heavy.thing != null or _hands.haul.friend != null:
		return []
	if _move == Move.PUNCH:
		if side == _side and part < 1.0:
			return [&"punch", _between(_between(GUARD, COCKED, _power if part < OUT else 0.0), STRUCK, _there_and_back(part)), 1.0]
		return [&"guard", GUARD, 1.0]
	if wind > 0.0:
		return [&"guard", _between(GUARD, COCKED, smoothstep(0.0, 1.0, wind)) if side == Hands.RIGHT else GUARD, 1.0]
	if _hands.reaching and side == Hands.RIGHT:
		return [&"reach", REACHING, 0.1]
	return []


static func _between(from: Array[Vector3], to: Array[Vector3], much: float) -> Array[Vector3]:
	return [from[0].lerp(to[0], much), from[1].lerp(to[1], clampf(much, 0.0, 1.0)), from[2].lerp(to[2], clampf(much, 0.0, 1.0))]


## 0..1: there at once, then slowly back.
static func _there_and_back(part: float) -> float:
	if part < OUT:
		return pow(part / OUT, 2.0) * 1.08
	return 1.08 * (1.0 - smoothstep(OUT, 1.0, part))


func _posed(pose: Array[Vector3], out: float) -> Transform3D:
	var over := Vector3(out, 1.0, 1.0)
	return Transform3D(Basis.looking_at(pose[1] * over, pose[2] * over), pose[0] * over * _hands.player.size + _tremble())


## What he swings: drawn back as he winds up, all the way through as he strikes, and back.
func _swing(thing: Thing) -> float:
	if thing.def.work != ThingDef.Work.SWING:
		return 0.0
	if _move != Move.SWING:
		return -smoothstep(0.0, 1.0, _hands.wind)
	var part := _since / SECONDS[Move.SWING]
	if part < 0.4:
		return lerpf(-lerpf(0.4, 1.0, _power), 1.0, pow(part / 0.4, 1.6))
	return 1.0 - smoothstep(0.4, 1.0, part)


# --- Springs --------------------------------------------------------------------------------------------------------------------

func _tremble() -> Vector3:
	var tired := _hands.player.tired()
	var wound := Vector3(sin(_time * 47.0), sin(_time * 61.0 + 1.0), sin(_time * 53.0 + 2.0) * 0.5) * SHAKE * smoothstep(0.5, 1.0, _hands.wind)
	return wound + Vector3(sin(_time * 33.0), sin(_time * 41.0 + 1.0), sin(_time * 29.0 + 2.0) * 0.5) * TIRED_SHAKE * tired * tired


## 0 to 1: how far his fingers have slipped open on what he holds. Spent as he gets, they creep open and he catches it again,
## further and more often each time: the warning before they let go.
func slips() -> float:
	var worn := smoothstep(SLIPS_FROM, 1.0, _hands.player.tired())
	return worn * lerpf(0.2, 1.0, _slip_part * _slip_part) if worn > 0.0 else 0.0


## What he holds sinks and tips in his hands as they open.
func _slipping() -> Transform3D:
	var slips := slips()
	return Transform3D(Basis.from_euler(Vector3(-0.3 * slips, 0.0, 0.1 * slips)), Vector3(0.0, -SLIP_DROPS * slips, 0.0))


## What he holds lags behind his view a little, the heavier the more.
func _sway(delta: float) -> Transform3D:
	var player := _hands.player
	var look := Vector2(angle_difference(_turn_was.x, player.yaw), player.pitch - _turn_was.y)
	_turn_was = Vector2(player.yaw, player.pitch)
	var change := Basis(Vector3.UP, player.yaw).inverse() * (player.velocity - _speed_was)
	_speed_was = player.velocity
	if player.local == null or change.length() > 6.0 or delta <= 0.0:
		return Transform3D(Basis.IDENTITY, _tremble()) * _slipping()
	delta = minf(delta, 0.033)
	var main := _hands.main()
	var heavy := clampf(sqrt(main.thing.def.mass / 4.0), 0.5, 1.6) if main != null else 1.0
	_off_speed += Vector3(look.x, -look.y, 0.0) * 2.0 * heavy - change * 0.08 * heavy
	_off_speed += (-_off * SPRING / heavy - _off_speed * DAMP) * delta
	_off = (_off + _off_speed * delta).limit_length(SWAY_MOST)
	return Transform3D(Basis.from_euler(Vector3(_off.y * 1.4, -_off.x * 1.4, -_off.x * 1.8)), _off + _tremble()) * _slipping()
