class_name KeeperShow
extends RefCounted
## What is seen of a keeper, on every machine: the guy, his broom, and what he does with his hands. It decides nothing.

const BROOM := preload("res://kit/models/things/broom.glb")
const CRATE := preload("res://kit/models/stops/beer_crate.glb")
const HELD_AT := 0.87                           ## metres from the bristles' end to the middle of his grip
const SECONDS: Dictionary[Keeper.Sign, float] = {
	Keeper.Sign.NODS: 0.9, Keeper.Sign.REFUSES: 1.1, Keeper.Sign.POINTS: 1.3, Keeper.Sign.SWINGS: 0.75,
	Keeper.Sign.WAVES: 1.7,
}

var figure: Figure
var broom: Node3D
var crate: Node3D = null            ## what he stands on, to look over his counter

var _keeper: Keeper
var _home: Transform3D              ## his first post
var _tuning := KeeperTuning.standard()
var _sign := -1
var _since := 0.0
var _at := Vector3.ZERO             ## what he points at
var _talks := 0.0
var _time := randf() * 10.0
var _wipes := 2.0                   ## seconds: under 0 he wipes, until -wipes_for
var _swing := 0.0                   ## -1 drawn back, 1 through
var _was: Keeper.Doing = Keeper.Doing.STANDS
var _busy := false


func _init(keeper: Keeper) -> void:
	_keeper = keeper
	_home = keeper.post
	figure = Figure.create(Outfit.for_keeper(keeper.kind if Outfit.KEEPERS.has(keeper.kind) else &"gas_station"))
	figure.top_level = true
	broom = BROOM.instantiate() as Node3D
	broom.top_level = true
	broom.visible = false
	if _tuning.stands_up.has(keeper.kind):
		crate = CRATE.instantiate() as Node3D
		crate.top_level = true
		crate.transform = _home * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.15, 0.243, 0.0))      # (on its end)


func begin(what: Keeper.Sign, at: Vector3) -> void:
	_sign = what
	_since = 0.0
	_at = at


func talk(time: float) -> void:
	_talks = time


func step(at: Vector3, delta: float) -> void:
	_time += delta
	_since += delta
	if _sign >= 0 and _since > SECONDS[_sign as Keeper.Sign]:
		_sign = -1
	_talks -= delta
	figure.loudness = absf(sin(_time * 17.0) * 0.6 + sin(_time * 7.3) * 0.4) if _talks > 0.0 else 0.0
	_fall_or_rise()
	var yaw := _keeper.yaw
	figure.look_pitch = _keeper.pitch
	if _sign == Keeper.Sign.NODS:
		figure.look_pitch += sin(_since * 14.0) * 0.35
	elif _sign == Keeper.Sign.REFUSES:
		yaw += sin(_since * 15.0) * 0.4
	var calm := _keeper.doing == Keeper.Doing.STANDS
	var forward := _tuning.leans if _keeper.doing == Keeper.Doing.PEERS else (_tuning.shouts_leans if _keeper.doing == Keeper.Doing.SHOUTS else 0.0)
	figure.lean = Vector2(sin(_time * 0.7) * 0.05 if calm else 0.0, forward)
	figure.pose(at + Vector3.UP * _lift(at), yaw, _keeper.velocity, delta)
	_move_hands(delta, calm)


func _fall_or_rise() -> void:
	if _keeper.doing == _was:
		return
	if _keeper.doing == Keeper.Doing.LIES:
		_free_hands()
		figure.fall(_keeper.velocity)
	elif _was == Keeper.Doing.LIES:
		figure.get_up()
	_was = _keeper.doing


## At his post he stands on his crate: nothing but the picture of him is higher.
func _lift(at: Vector3) -> float:
	if crate == null or figure.is_limp():
		return 0.0
	return _tuning.stands_up[_keeper.kind] * (1.0 - smoothstep(0.15, 0.5, at.distance_to(_home.origin)))


func _move_hands(delta: float, calm: bool) -> void:
	var sweeps := calm and _tuning.sweepers.has(_keeper.kind) and _sign not in [Keeper.Sign.POINTS, Keeper.Sign.WAVES]
	broom.visible = _keeper.is_cross or sweeps
	figure.twist = 0.0
	if figure.is_limp():
		_drop_broom()
	elif _keeper.is_cross:
		_wield(delta)
	elif _sign == Keeper.Sign.POINTS:
		_point()
	elif _sign == Keeper.Sign.WAVES:
		_wave()
	elif sweeps:
		_hold_broom(0.0)
	elif not (calm and _tuning.counters.has(_keeper.kind) and _wipe(delta)):
		_free_hands()


func _wield(delta: float) -> void:
	var to := -0.35
	var quick := 9.0
	if _sign == Keeper.Sign.SWINGS:
		to = -1.0 if _since < _tuning.swing_winds - 0.08 else 1.0
		quick = 12.0 if to < 0.0 else 32.0
	elif _keeper.doing == Keeper.Doing.SHAKES or _keeper.velocity.length() < 0.3:
		to = -0.45 + sin(_time * 13.0) * 0.4
		quick = 30.0
	_swing = lerpf(_swing, to, 1.0 - exp(-quick * delta))
	figure.twist = _swing * 0.6
	_hold_broom(1.0)


func _hold_broom(ready: float) -> void:
	broom.global_transform = figure.hold_broom(ready, _swing if ready > 0.0 else 0.0) * Transform3D(Basis.IDENTITY, Vector3.DOWN * HELD_AT)
	_busy = true


## It stays in the hand of one who lies there.
func _drop_broom() -> void:
	var palm := figure.palm(Figure.Hand.RIGHT)
	broom.global_transform = Transform3D(Basis(palm.basis.x, Vector3.UP.cross(palm.basis.x).normalized(), Vector3.UP).orthonormalized(), palm.origin) \
			* Transform3D(Basis.IDENTITY, Vector3.DOWN * HELD_AT)


func _point() -> void:
	var body := figure.global_transform
	var shoulder := body * Vector3(0.22, 0.86, 0.0)
	var way := (_at - shoulder).normalized()
	var part := smoothstep(0.0, 0.2, _since) * (1.0 - smoothstep(1.1, 1.3, _since))
	var jabs := sin(_since * 19.0) * 0.07 if _keeper.doing == Keeper.Doing.SHOUTS else 0.0          # (YOU!)
	figure.reach(Figure.Hand.RIGHT, Transform3D(Basis.looking_at(way, Vector3.UP), shoulder + way * (lerpf(0.2, 0.5, part) + jabs)))
	figure.shape_hand(Figure.Hand.RIGHT, HandPoses.Pose.POINT)
	_busy = true


## An open hand high over his head, from side to side.
func _wave() -> void:
	var body := figure.global_transform
	var up := smoothstep(0.0, 0.25, _since) * (1.0 - smoothstep(1.45, 1.7, _since))
	var side := sin(_since * 13.0) * 0.5 * up
	var shoulder := body * Vector3(0.24, 0.86, 0.0)
	var way := (body.basis * Vector3(0.45 + side, lerpf(-0.6, 1.3, up), -0.25)).normalized()
	figure.reach(Figure.Hand.RIGHT, Transform3D(Basis.looking_at(way, body.basis.z), shoulder + way * 0.44))
	figure.shape_hand(Figure.Hand.RIGHT, HandPoses.Pose.OPEN)
	_busy = true


## The counter before him, now and then.
func _wipe(delta: float) -> bool:
	_wipes -= delta
	if _wipes > 0.0 or _talks > 0.0 or absf(angle_difference(_keeper.yaw, _home.basis.get_euler().y)) > 0.6:      # (turned away from it)
		return false
	if _wipes < -_tuning.wipes_for:
		_wipes = randf_range(_tuning.wipes_every.x, _tuning.wipes_every.y)
	figure.wipe(_tuning.counters[_keeper.kind] - (_tuning.stands_up[_keeper.kind] if crate != null else 0.0))
	_busy = true
	return true


func _free_hands() -> void:
	if _busy:
		figure.let_go()
		_busy = false
