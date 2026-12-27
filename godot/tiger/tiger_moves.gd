class_name TigerMoves
extends RefCounted
## Moves the tiger, on the host: it walks where its chest points, its hips come after like a trailer, and it leaps in an arc that
## surely lands. All places are seen from what it is on.

const EDGE := 0.18                  ## from the nearest place to stand
const LENGTH := 0.5                 ## from its chest to its hips, for how they follow

var speed := 0.0
var yaw := 0.0
var hips := 0.0

var _tiger: Tiger
var _tuning: TigerTuning
var _from := Vector3.ZERO           ## of a leap
var _to := Vector3.ZERO
var _way := 0.0
var _flies := false


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	_tuning = Tiger.TUNING
	placed()


func placed() -> void:
	yaw = _tiger.in_frame().basis.get_euler().y
	hips = yaw
	speed = 0.0
	_flies = false


## It is measured from something else now, turned this much.
func turned(by: float) -> void:
	yaw = wrapf(yaw + by, -PI, PI)
	hips = wrapf(hips + by, -PI, PI)


func at() -> Vector3:
	return _tiger.in_frame().origin


func way_to(to: Vector3) -> float:
	return atan2(to.x - at().x, to.z - at().z)


## How far it would have to turn to look there.
func off_from(to: Vector3) -> float:
	return wrapf(way_to(to) - yaw, -PI, PI)


## Stays where it is, and turns to look there, if anywhere. backs: how fast it goes backwards meanwhile.
func stand(delta: float, to := Vector3.INF, rate := 1.0, backs := 0.0) -> void:
	speed = move_toward(speed, -backs, _tuning.gathers * delta)
	var turns := 0.0
	if to.is_finite() and Vector2(to.x - at().x, to.z - at().z).length() > 0.15:
		var off := off_from(to)
		turns = clampf(off * 5.0, -_tuning.turn_rate * rate, _tuning.turn_rate * rate) * delta
	put(_on_board(at() + Vector3(sin(yaw), 0.0, cos(yaw)) * speed * delta), yaw + turns, delta)


## A step on its way there. It walks in curves: where it isn't looking yet it goes slowly.
func go(to: Vector3, fast: float, delta: float) -> void:
	var off := off_from(to)
	var near := Vector2(to.x - at().x, to.z - at().z).length()
	var wanted := fast * clampf(cos(off) * 1.15, 0.1, 1.0)
	if near < 0.5 and absf(off) > 0.8:
		wanted *= 0.4                         # (or it would go round and round it)
	speed = move_toward(speed, wanted, _tuning.gathers * delta * (1.6 if wanted < speed else 1.0))
	var most := lerpf(_tuning.turn_rate, _tuning.turn_rate_fast, clampf(speed / _tuning.bound_speed, 0.0, 1.0)) * delta
	var next := at() + Vector3(sin(yaw), 0.0, cos(yaw)) * speed * delta
	next.y = move_toward(at().y, to.y, maxf(speed, 0.5) * 0.5 * delta)
	put(_on_board(next), yaw + clampf(off * 8.0 * delta, -most, most), delta)


## Not over an edge, however fast it comes.
func _on_board(next: Vector3) -> Vector3:
	var ground := _tiger.ground
	if _tiger.inside or _tiger.ride == null or not ground.is_ready:
		return next
	var off := ground.off(_tiger.ride, next)
	if off < EDGE or off < ground.off(_tiger.ride, at()):
		return next
	speed = 0.0
	var spot := ground.nearest(_tiger.ride, at(), INF)          # (beside the planks: back onto them, or it would stand there for good)
	return at().move_toward(ground.places[spot], _tuning.creep_speed * _tiger.get_physics_process_delta_time()) if off >= EDGE and spot >= 0 else at()


## Exactly there. Its hips follow by themselves.
func put(to: Vector3, new_yaw: float, delta: float) -> void:
	var moved := to - at()
	var flat := Vector2(moved.x, moved.z).length()
	var turns := wrapf(new_yaw - yaw, -PI, PI)
	yaw = wrapf(new_yaw, -PI, PI)
	var ahead := Vector2(moved.x, moved.z).dot(Vector2(sin(yaw), cos(yaw)))
	var off := wrapf(yaw - hips, -PI, PI)
	hips += off * (1.0 - exp(-maxf(ahead, 0.0) / LENGTH))
	off = wrapf(yaw - hips, -PI, PI)
	if absf(turns) < 0.4 * delta and flat < 0.2 * delta and absf(off) > _tuning.bend_rests or absf(off) > _tuning.bend_most * 0.8:
		hips += clampf(off, -_tuning.hips_rate * delta, _tuning.hips_rate * delta)
	off = clampf(wrapf(yaw - hips, -PI, PI), -_tuning.bend_most, _tuning.bend_most)
	hips = wrapf(yaw - off, -PI, PI)
	_tiger.moved(Transform3D(Basis(Vector3.UP, yaw), to), moved / delta, turns / delta, -off)


# --- Leaps -----------------------------------------------------------------------------------------------------------------------------------------

## Off to there, on that Ride (null: the ground), at once.
func leap(onto: Ride, to: Vector3) -> void:
	_tiger.change_to(onto)
	_from = at()
	_to = to
	_way = way_to(to)
	_flies = true
	_tiger.does(Tiger.Act.LEAP)


func flies() -> bool:
	return _flies


## Returns true in the step in which it lands.
func fly(delta: float) -> bool:
	var part := minf(_tiger.acted / _tuning.leap_seconds, 1.0) if _tiger.act == Tiger.Act.LEAP else 1.0
	var flat := _from.lerp(_to, part)
	var rises := _tuning.leap_rises + maxf(_to.y - _from.y, 0.0) * 0.25
	flat.y += rises * 4.0 * part * (1.0 - part)
	speed = Vector2(_to.x - _from.x, _to.z - _from.z).length() / _tuning.leap_seconds
	hips = lerp_angle(hips, _way, 1.0 - exp(-12.0 * delta))
	put(flat, lerp_angle(yaw, _way, 1.0 - exp(-16.0 * delta)), delta)
	if part < 1.0:
		return false
	_flies = false
	speed = 0.0
	_tiger.does(Tiger.Act.LAND)
	return true
