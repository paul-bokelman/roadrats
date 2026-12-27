class_name TigerCaptive
extends RefCounted
## What the tiger does in its cage, on the host: calm it lies and looks about; restless it stands, turns round, growls and puts a
## paw through the bars; angry it throws itself against them. Everybody can see it coming. Before it breaks out it goes for the
## door. When the rules let it out it leaves through the open door. Places are seen from the cage's floor; the door is at +Z.

const HALF_TURN: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(-0.13, 0.10, 0.75), Vector3(-0.06, 0.24, 1.85), Vector3(0.09, 0.16, 2.75), Vector3(0.0, 0.0, PI)]     ## turning round where there is no room: to the side, ahead, how far round
const OUTSIDE := 1.45               ## its chest is this far along when it no longer counts as in the cage

var _tiger: Tiger
var _tuning: TigerTuning
var _faces := 1.0                   ## 1: the door. -1: the back
var _turns := -1.0                  ## how far it has turned round, 0 to 1; less: it doesn't
var _side := 1.0
var _next := 1.0                    ## seconds until it thinks of something
var _strikes := 2.0
var _growls := 3.0
var _rests := true
var _meal: Node3D = null
var _eats := 0.0
var _leaves := false
var _bored := Vector3(0.0, 0.8, 3.0)


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	_tuning = Tiger.TUNING


## Put there, facing the door (1) or the back (-1).
func begins(facing: float) -> void:
	_faces = facing
	_turns = -1.0
	_leaves = false
	_meal = null
	_eats = 0.0


## It has just come in, for this.
func comes_in(meal: Node3D) -> void:
	_faces = 1.0 if cos(_tiger.moves.yaw) > 0.0 else -1.0
	_turns = -1.0
	_leaves = false
	_begin_meal(meal)


func step(delta: float) -> void:
	var angry := _tiger.mood >= RunTiger.Mood.ANGRY or _tiger.wants_out
	var mood := 1.0 if angry else 0.55 if _tiger.mood == RunTiger.Mood.RESTLESS else 0.0
	_tiger.temper = move_toward(_tiger.temper, mood, delta * 0.8)
	var who := TigerPeople.nearest(_tiger.cage.global_position, 9.0)
	_watch(who, delta)
	if angry or _tiger.cage.door_open:
		_tiger.ground.step()                      # (it will want to know where to go)
	_tiger.low = move_toward(_tiger.low, 0.35 + mood * 0.65, delta * 1.5)      # (its eyes under the door's top rail)
	if _tiger.wants_out and _meal == null:
		_leave(delta)
		return
	_leaves = false
	if _turns >= 0.0:
		_turn_round(delta, angry)
		return
	_tiger.moves.put(_tiger.moves.at().move_toward(Vector3.ZERO, 0.5 * delta), lerp_angle(_tiger.moves.yaw, 0.0 if _faces > 0.0 else PI, 1.0 - exp(-6.0 * delta)), delta)
	if _meal != null or _eats > 0.0:
		_eat(delta)
		return
	_tiger.lies = _rests and not angry and mood < 0.3
	if _tiger.is_busy():
		return
	_next -= delta
	_strikes -= delta
	_growls -= delta
	if angry:
		_rage(who)
	elif mood > 0.3:
		_fret(who)
	elif _next < 0.0:
		_idle(who)


# --- What it feels like ----------------------------------------------------------------------------------------------------------------------------

func _watch(who: Player, delta: float) -> void:
	var to := _bored
	if who != null:
		to = _tiger.frame().affine_inverse() * TigerPeople.face(who)
	_tiger.watches = _tiger.watches.lerp(to, 1.0 - exp(-9.0 * delta))


## Which side of it something is on: 1 left.
func _side_of(at: Vector3) -> float:
	return 1.0 if (_tiger.in_frame().affine_inverse() * at).x > 0.0 else -1.0


func _is_behind(at: Vector3) -> bool:
	return absf(_tiger.moves.off_from(at)) > 1.95


func _idle(who: Player) -> void:
	_next = randf_range(_tuning.idles_every.x, _tuning.idles_every.y)
	_bored = Vector3(randf_range(-4.0, 4.0), randf_range(0.2, 1.2), 4.0 * _faces)
	var chance := randf()
	if who != null and _is_behind(_tiger.watches) and chance < 0.6:
		_rests = false
		_begin_turn()
	elif chance < 0.25:
		_tiger.does(Tiger.Act.YAWN)
	elif chance < 0.9:
		_rests = randf() < _tuning.lies_share


func _fret(who: Player) -> void:
	_rests = false
	var at := _tiger.watches
	if who != null and _is_behind(at) or _next < 0.0:
		_next = randf_range(_tuning.idles_every.x, _tuning.idles_every.y) * 0.5
		_begin_turn()
	elif _strikes < 0.0 and who != null and absf(at.x) > 0.6 and at.length() < _tuning.paws_within + 0.6:
		_strikes = randf_range(_tuning.lunges_every.x, _tuning.lunges_every.y)
		_tiger.does(Tiger.Act.PAW, _side_of(at))
	elif _growls < 0.0:
		_growls = randf_range(_tuning.growls_every.x, _tuning.growls_every.y) * 1.6
		_tiger.does(Tiger.Act.ROAR)


func _rage(who: Player) -> void:
	_rests = false
	if _tiger.breaks_soon:
		if _faces < 0.0:
			_begin_turn()
		elif _strikes < 0.0:
			_strikes = 0.45
			_tiger.does(Tiger.Act.RAM)
		return
	if _strikes < 0.0:
		_strikes = randf_range(_tuning.lunges_every.x, _tuning.lunges_every.y)
		var at := _tiger.watches
		if who != null and absf(at.x) < 0.7 and at.z * _faces > 0.0:
			_tiger.does(Tiger.Act.RAM)
		else:
			_tiger.does(Tiger.Act.LUNGE, _side_of(at) if who != null else signf(randf() - 0.5))
	elif _next < 0.0 or who != null and _is_behind(_tiger.watches):
		_next = randf_range(2.0, 5.0)
		_begin_turn()
	elif _growls < 0.0:
		_growls = randf_range(_tuning.growls_every.x, _tuning.growls_every.y)
		_tiger.does(Tiger.Act.ROAR)


# --- Turning round ------------------------------------------------------------------------------------------------------------------------------------

func _begin_turn() -> void:
	if _turns < 0.0:
		_turns = 0.0
		_side = -1.0 if (_tiger.in_frame().affine_inverse() * _tiger.watches).x > 0.0 else 1.0
		_tiger.lies = false


func _turn_round(delta: float, fast: bool) -> void:
	if _tiger.look != null and _tiger.look.lying > 0.35:
		return                                # (up first)
	_turns = minf(_turns + delta / (_tuning.turn_seconds_angry if fast else _tuning.turn_seconds), 1.0)
	var way := smoothstep(0.0, 1.0, _turns) * (HALF_TURN.size() - 1)
	var i := mini(floori(way), HALF_TURN.size() - 2)
	var key := HALF_TURN[i].lerp(HALF_TURN[i + 1], way - i)
	var from := 0.0 if _faces > 0.0 else PI
	var to := Vector3(key.x * -_side * _faces, 0.0, key.y * _faces)
	_tiger.moves.put(to, from - key.z * _side, delta)
	if _turns >= 1.0:
		_turns = -1.0
		_faces = -_faces


# --- Eating, and leaving ---------------------------------------------------------------------------------------------------------------------------------

## Meat has landed in there.
func smells(meal: Node3D) -> void:
	if _meal == null and _eats <= 0.0:
		_begin_meal(meal)


func _begin_meal(meal: Node3D) -> void:
	_meal = meal
	_eats = _tuning.eats_seconds


func _eat(delta: float) -> void:
	if not is_instance_valid(_meal):         # (somebody else took it away. A freed one is == null too)
		_meal = null
		_eats = 0.0
		if _tiger.act == Tiger.Act.EAT:
			_tiger.does(Tiger.Act.NONE)
		return
	var at := _tiger.frame().affine_inverse() * _meal.global_position
	_tiger.watches = _tiger.watches.lerp(at, 1.0 - exp(-9.0 * delta))
	if at.z * _faces < -0.1:
		_begin_turn()
		return
	_tiger.lies = true
	if _tiger.act != Tiger.Act.EAT and not _tiger.is_busy():
		_tiger.does(Tiger.Act.EAT)
	_eats -= delta
	if _eats <= 0.0:
		var eaten := _meal
		_meal = null
		_rests = true
		_tiger.does(Tiger.Act.NONE)
		_tiger.ate.emit(eaten)


## Out through the door: round to it first if it must.
func _leave(delta: float) -> void:
	_tiger.lies = false
	if _tiger.act == Tiger.Act.EAT:
		_tiger.does(Tiger.Act.NONE)
	if _turns >= 0.0 or _faces < 0.0 and not _leaves:
		_begin_turn()
		_turn_round(delta, true)
		return
	_leaves = true
	var at := _tiger.moves.at()
	var over := smoothstep(0.95, OUTSIDE + 0.2, at.z)
	_tiger.low = move_toward(_tiger.low, 0.7, delta * 3.0)
	_tiger.moves.go(Vector3(0.0, 0.0, OUTSIDE + 1.0), _tuning.trot_speed, delta)
	var to := _tiger.moves.at()
	to.y = -TigerCage.FLOOR * over
	_tiger.moves.put(to, _tiger.moves.yaw, delta)
	_barge(at)
	if at.z > OUTSIDE:
		_leaves = false
		_tiger.change_cage(false)


## Whoever stands before the door goes over: it doesn't wait for him, and it would stand in him.
func _barge(at: Vector3) -> void:
	for who: Player in Player.everyone:
		if who.down or who.seat != null or not _tiger.hunts.call(who):
			continue
		var him := _tiger.frame().affine_inverse() * who.place().origin
		if absf(him.x) > 0.6 or absf(him.y) > 1.0 or him.z < at.z or him.z > at.z + _tuning.barges_from:
			continue
		var push := Vector3(_tuning.barge_push.x * (1.0 if him.x >= 0.0 else -1.0), _tuning.barge_push.y, _tuning.barge_push.z)
		_tiger.knock.call(who, _tuning.barge_downs, _tiger.frame().basis.orthonormalized() * push)
