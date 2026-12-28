class_name Lashing
extends Node
## The ropes over something heavy (any LooseThing) that stands on a Ride, down to the Ride's anchors on either side. Give a load
## one on every machine: Lashing.give(load, mount, ropes). While a rope holds, the load stays where it stood; jolts work each rope
## looser, the load shifts and knocks in the slack, and at the end the rope lets go and lies there as a `rope` thing. Anybody
## can tighten a loose one or undo it, and tie a `rope` thing over a load that stands on the deck. The host decides.
##   Anchors: the nodes of the mount's look called anchor_* (one to the left and one to the right make a pair); a Ride without
##   any gets two pairs on the edges of its deck.
##   Where a rope lies on the load: give() takes a function (rope: int) -> PackedVector3Array for that, the points seen from
##   the load, from its left to its right; without one, over the top of its box.

signal changed                                  ## every machine: a rope came or went: count()
signal worked(rope: int, looseness: float)      ## every machine: a jolt worked it looser, or somebody pulled it tight. 0 tight to 1
signal knocked(strength: float)                 ## every machine: the load came to the end of its slack. 0 to 1
signal let_go(rope: int, by: Node)              ## every machine: it is off. by: who undid it; null: it worked loose

const TUNING: LashingTuning = preload("res://cargo/lashing_tuning.tres")
const NONE := -1.0
const ROPE := &"rope"
const ANCHORS: Array[String] = ["anchor_*", "strap_*"]     ## the first of these that the mount has (the second: models from before the rings)
const LOOKS_EVERY := 30             ## steps

var load: LooseThing
var mount: Ride
var home := Transform3D.IDENTITY    ## host: where it stands while a rope holds it, seen from the mount
var socket: Socket                  ## takes a rope, while one more can go over it

var _starts_with := 0
var _lies_over := Callable()
var _anchors: Array[PackedVector3Array] = []    ## of every pair: left, right, seen from the mount
var _state := PackedFloat32Array()  ## every machine: how loose the rope of each pair is, in steps; NONE: there is none
var _loose := PackedFloat32Array()  ## host: exactly
var _ropes: Array[LashingRope] = []
var _at := Vector2.ZERO             ## host: how far the load is out of its place: to the left, to the front
var _speed := Vector2.ZERO
var _moved := false                 ## and whether it is anywhere but at home
var _quiet := 0.0                   ## seconds until the next knock is told
var _steps := 0
var _calm := Vector3.ZERO           ## host: what the mount does slowly: a bend, braking, a slope
var _peak := 0.0                    ## the hardest of the jolt that is going on
var _jolt_wait := 0.0


## Every machine. ropes: so many are tied from the start. lies_over: where a rope lies on this load (see above).
static func give(to: LooseThing, on: Ride, ropes := 0, lies_over := Callable()) -> Lashing:
	var made := Lashing.new()
	made.name = "Lashing"
	made.load = to
	made.mount = on
	made._starts_with = ropes
	made._lies_over = lies_over
	to.add_child(made)
	return made


## The one on a load, or null.
static func of(what: Node) -> Lashing:
	return what.get_node_or_null(^"Lashing") as Lashing if what != null else null


func _ready() -> void:
	process_physics_priority = Traveller.PRIORITY
	if not load.is_node_ready():
		await load.ready
	_find_anchors()
	_state.resize(_anchors.size())
	_state.fill(NONE)
	_loose = _state.duplicate()
	_ropes.resize(_anchors.size())
	socket = Socket.new()
	socket.name = "TakesRope"
	socket.takes = [ROPE]
	socket.prompt = "Tie it down"
	socket.reach = 2.6
	socket.wide = 0.6
	socket.enabled = false
	socket.position = HoldPose.box(load.solid).get_center()
	load.add_child(socket)
	if not Net.is_host():
		return
	socket.filled.connect(func(_thing: Thing, by: Player) -> void: tie(by))
	mount.crashed.connect(func(speed: float) -> void: jolt(maxf(speed - TUNING.crash_from, 0.0) * TUNING.works_crash))
	Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"show", [Array(_state), -1, null]))
	for i in _starts_with:
		tie()


## The pairs, in the order they lie along the mount, from the front.
func _find_anchors() -> void:
	var into := mount.look.global_transform.affine_inverse()
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for called: String in ANCHORS:
		left.clear()
		right.clear()
		for found: Node in mount.look.find_children(called, "Node3D", true, false):
			var at := into * (found as Node3D).global_position
			(left if at.x > 0.0 else right).append(at)
		if not left.is_empty() and not right.is_empty():
			break
	if left.is_empty() or right.is_empty():
		var deck := mount.deck.outline
		for along: float in [1.0 / 6.0, -1.0 / 6.0]:
			var z := deck.get_center().z + deck.size.z * along
			_anchors.append(PackedVector3Array([Vector3(deck.end.x, mount.deck_height, z), Vector3(deck.position.x, mount.deck_height, z)]))
		return
	left.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	for one: Vector3 in left:
		var other := right[0]
		for each: Vector3 in right:
			other = each if absf(each.z - one.z) < absf(other.z - one.z) else other
		_anchors.append(PackedVector3Array([one, other]))


# --- For everybody -------------------------------------------------------------------------------------------------------

## How many ropes hold it.
func count() -> int:
	var out := 0
	for one: float in _state:
		out += 1 if one != NONE else 0
	return out


func holds() -> bool:
	return count() > 0


## How many ropes there is room for on this mount.
func room() -> int:
	return _anchors.size()


## 0 tight to 1 about to let go; -1: no rope there.
func looseness(rope: int) -> float:
	return _state[rope] if rope >= 0 and rope < _state.size() else NONE


## How much the load can move, 0 to 1: every rope that is loose or missing gives. Tight ropes give nothing at all.
func gives() -> float:
	var held := 0.0
	var tied := 0
	for one: float in _state:
		if one != NONE:
			held += 1.0 - one
			tied += 1
	return 0.0 if tied == 0 else clampf(1.0 - held / maxi(tied, TUNING.holds_fully), 0.0, 1.0)


## Whether another rope could go over it now: it stands upright and still on the mount, and a pair of anchors is free.
func can_tie() -> bool:
	if load.ride != mount or mount.is_tipped() or not load.visible:
		return false
	if not holds():
		var slides := load.true_velocity() - mount.velocity_at(load.global_position)
		if load.in_frame().basis.y.y < TUNING.upright or slides.length() > TUNING.still:
			return false
	return _free_pair() >= 0


## The free pair of anchors nearest the load, if a rope reaches from there; -1: none.
func _free_pair() -> int:
	var along := load.in_frame().origin.z
	var best := -1
	var nearest := TUNING.reaches
	for i in _anchors.size():
		var off := absf(_anchors[i][0].z - along)
		if _state[i] == NONE and off < nearest:
			nearest = off
			best = i
	return best


## Where that rope lies on the load, seen from the load, from its left to its right.
func over(rope: int) -> PackedVector3Array:
	if _lies_over.is_valid():
		return _lies_over.call(rope) as PackedVector3Array
	var box := HoldPose.box(load.solid)
	var where := load.in_frame().affine_inverse() * _anchors[rope][0] if load.ride == mount else box.get_center()
	var z := clampf(where.z, box.position.z + box.size.z * 0.2, box.end.z - box.size.z * 0.2)
	return PackedVector3Array([Vector3(box.end.x, box.end.y, z), Vector3(box.position.x, box.end.y, z)])


# --- The host ----------------------------------------------------------------------------------------------------------------

## Host: another rope over it. False: it can't be done.
func tie(_by: Node = null) -> bool:
	if not Net.is_host() or not can_tie():
		return false
	var pair := _free_pair()
	if not holds():
		_take_home()
	_loose[pair] = 0.0
	_tell()
	return true


## Host: that rope off.
func undo(rope: int, by: Node = null) -> void:
	if Net.is_host() and looseness(rope) != NONE:
		_release(rope, by)


## Host: something shook it (an event, a blow): every rope so much looser, of 1.
func jolt(amount: float) -> void:
	if Net.is_host() and holds() and amount > 0.0:
		_work(amount)


## Host: somebody used that rope: loose, he pulls it tight; tight, he undoes it.
func handled(rope: int, by: Node) -> void:
	if not Net.is_host() or looseness(rope) == NONE:
		return
	if _state[rope] >= TUNING.tightens_from:
		_loose[rope] = 0.0
		_tell()
	else:
		_release(rope, by)


## It stands where it stood, upright, and nothing but the slack moves it from there.
func _take_home() -> void:
	var at := load.in_frame()
	home = Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), at.origin)
	_at = Vector2.ZERO
	_speed = Vector2.ZERO
	_moved = false
	_hold()
	load.put_on(mount, home)


func _hold() -> void:
	load.solid.freeze = true
	var thing := load as Thing
	if thing == null:
		return
	for hands: Hands in thing.holders.duplicate():      # (nobody drags off what is tied down)
		Net.tell_all(hands, &"has_heavy", [null])


func _release(rope: int, by: Node) -> void:
	_loose[rope] = NONE
	var lies := _anchors[rope][0].lerp(home.origin, 0.45)
	_tell(rope, by)
	if is_instance_valid(Things._now):
		Things._now.put_out(ROPE, Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(lies.x, mount.deck_height + 0.05, lies.z)), Vector3.ZERO, mount)
	if not holds():
		_set_free()


## The last rope is off: it goes on from where the slack had it, as fast as it went there.
func _set_free() -> void:
	load.solid.freeze = false
	load.solid.sleeping = false
	load.solid.linear_velocity = Vector3(_speed.x, 0.0, _speed.y)
	load.solid.angular_velocity = Vector3(_speed.y, 0.0, -_speed.x) * 0.5
	_at = Vector2.ZERO
	_speed = Vector2.ZERO
	_moved = false
	if load is Thing:
		(load as Thing).stir()


## Every rope looser, each as it is made: one goes first.
func _work(amount: float) -> void:
	var before := _steps_of(_loose)
	var gone := false
	for i in _loose.size():
		if _loose[i] == NONE:
			continue
		_loose[i] += amount * _weakness(i)
		if _loose[i] >= 1.0:
			_release(i, null)
			gone = true
	if not gone and _steps_of(_loose) != before:
		_tell()


func _weakness(rope: int) -> float:
	return 1.0 + TUNING.varies * (1.0 if (rope + String(load.name).hash()) % 2 == 0 else -1.0)


## As everybody hears it: in a few steps.
func _steps_of(exact: PackedFloat32Array) -> PackedFloat32Array:
	var out := exact.duplicate()
	for i in out.size():
		if out[i] != NONE:
			out[i] = roundf(clampf(out[i], 0.0, 1.0) * TUNING.steps) / TUNING.steps
	return out


func _tell(off := -1, by: Node = null) -> void:
	Net.tell_all(self, &"show", [Array(_steps_of(_loose)), off, by])


func _physics_process(delta: float) -> void:
	_steps += 1
	if _steps % LOOKS_EVERY == 0:
		socket.enabled = can_tie()
	if not Net.is_host():
		return
	var felt := mount.felt
	_calm = _calm.lerp(felt, 1.0 - exp(-delta / TUNING.works_slow))
	if not holds():
		return
	if not load.solid.freeze or (load is Thing and not (load as Thing).holders.is_empty()):
		_hold()                         # (somebody took hold of it, or let go of it)
		_moved = true
	if mount.velocity.length_squared() > TUNING.works_moving * TUNING.works_moving:
		var looser := _worked_by((felt - _calm).length(), delta)
		if looser > 0.0:
			_work(looser)
			if not holds():
				return
	_shift(Vector2(felt.x, felt.z), delta)


## How much looser a step of such jerking makes a rope: a little all the time it is rough, and a lot at once after one very hard jolt.
func _worked_by(rough: float, delta: float) -> float:
	var amount := maxf(minf(rough, TUNING.works_most) - TUNING.works_from, 0.0) * TUNING.works_rate * delta
	_jolt_wait -= delta
	if rough > TUNING.jolts_from:
		_peak = maxf(_peak, rough)
	elif _peak > 0.0:
		if _jolt_wait <= 0.0:
			amount += (_peak - TUNING.jolts_from) * TUNING.jolt_slips
			_jolt_wait = TUNING.jolt_every
		_peak = 0.0
	return amount


## It shifts under what the ride does, as far as the ropes give, leans that way, and knocks at the end of it.
func _shift(push: Vector2, delta: float) -> void:
	var give := gives()
	_quiet -= delta
	if _speed == Vector2.ZERO and (give <= 0.0 or push.length() < TUNING.slack_grips):
		if _moved and give <= 0.0:
			_at = Vector2.ZERO
			_place(give)
		return
	_speed = (_speed + push * delta).move_toward(Vector2.ZERO, TUNING.slack_grips * delta)
	_at += _speed * delta
	for axis: int in [0, 1]:
		var most := TUNING.slack[axis] * give
		if absf(_at[axis]) > most:
			var hit := absf(_speed[axis])
			_at[axis] = signf(_at[axis]) * most
			_speed[axis] *= -0.2
			if hit > TUNING.knocks_from and _quiet <= 0.0:
				_quiet = TUNING.knocks_every
				Net.tell_all(self, &"knock", [clampf(hit / TUNING.knocks_most, 0.05, 1.0)])
	_place(give)


func _place(give: float) -> void:
	var most := TUNING.slack * maxf(give, 0.001)
	var lean := deg_to_rad(TUNING.leans) * give
	var over := Basis(Vector3.BACK, -_at.x / most.x * lean) * Basis(Vector3.RIGHT, _at.y / most.y * lean)
	_moved = _at != Vector2.ZERO
	load.put_on(mount, Transform3D(over * home.basis, home.origin + Vector3(_at.x, 0.0, _at.y)))


# --- Every machine -------------------------------------------------------------------------------------------------------------

## What the host says: how loose each rope is. off: that one went just now, by: undone by him.
func show(state: Array, off := -1, by: Node = null) -> void:
	var came_or_went := false
	for i in mini(state.size(), _state.size()):
		var was := _state[i]
		_state[i] = state[i]
		if _state[i] == was:
			continue
		if was == NONE:
			_ropes[i] = LashingRope.create(self, i, _anchors[i][0], _anchors[i][1])
			_ropes[i].loose = _state[i]
			add_child(_ropes[i])
			came_or_went = true
		elif _state[i] == NONE:
			_ropes[i].queue_free()
			_ropes[i] = null
			came_or_went = true
			let_go.emit(i, by if i == off else null)
		else:
			_ropes[i].show_loose(_state[i])
			worked.emit(i, _state[i])
	if came_or_went:
		changed.emit()
	socket.enabled = can_tie()


func knock(strength: float) -> void:
	knocked.emit(strength)
