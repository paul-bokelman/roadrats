class_name PlayerMovement
extends RefCounted
## The local player on his feet, in the air and on his back. It moves his body in whatever frame he is in, and decides when
## he changes from one frame to another: he is on a Ride as soon as he stands on it, and off once he has nothing of one near.

const SWINGS := 4                   ## heights that are tried
const FLAT := 0.7                   ## a floor's normal points up at least this much
const HANGS := 0.02                 ## metres: in the air, and for so many steps no higher or lower than this, he is wedged
const WEDGED := 30                  ## (at the top of a jump it is 13)
const SLOW := 1.0                   ## metres a second: he doesn't get up before he has nearly stopped rolling

var lift: PlayerLift
var tiptoe := 0.0                   ## metres his eyes are higher, to look over the wall in front of him
var fell_by := &""                  ## what last put him on his back: &"hit", &"landing", &"speed", &"ride", &"beam", &"truck"

var _player: Player
var _mover: CharacterBody3D
var _tuning: PlayerTuning
var _ledge: PlayerLedge
var _way := Vector3.ZERO            ## where the controls point (flat, in his frame, 0 to 1 long)
var _coyote := 0.0
var _jump_wait := 0.0               ## a jump pressed a moment ago
var _fall := 0.0                    ## how fast he came down
var _down_left := 0.0
var _hangs := 0                     ## steps in which he was in the air and stayed as high as he was
var _hangs_at := 0.0
var _braced := 0.0                  ## 1: he has caught himself, and stands firm however hard it brakes
var _peeks := 0
var _around := PhysicsShapeQueryParameters3D.new()
var _rides: Ride = null             ## whose bumps he hears
var _looks := 0
var _jumped := false                ## in the air by his own jump: only then he catches an edge
var _looks_for_rails := 0


func _init(player: Player) -> void:
	_player = player
	_mover = player.mover
	_tuning = player.tuning
	_ledge = PlayerLedge.new(player)
	lift = PlayerLift.new(player)


## Something else happened to him.
func forget() -> void:
	leave_off()
	lift.stop()
	_mover.velocity = Vector3.ZERO
	_player.on_floor = true
	_player.running = false
	_player.pushing = false
	_player.down = false


## He is somewhere else now: whatever he was in the middle of there is over.
func leave_off() -> void:
	_ledge.stop()
	_player.lag.stop()
	_player.pushing = false
	tiptoe = 0.0
	_fall = 0.0


## Where his hands are on the edge he pulls himself over, seen from what he stands on; INF: he doesn't.
func edge() -> Vector3:
	var at := _ledge.edge()
	return at - (Deck.origin_of(_player.ride) if _player.ride != null else Vector3.ZERO) if at.is_finite() else at


## Down he goes. He rolls on as fast as he was, and stays there for so many seconds.
func fall(seconds: float, by := &"hit") -> void:
	fell_by = by
	_down_left = maxf(_down_left if _player.down else 0.0, clampf(seconds, _tuning.down_least, _tuning.down_most))
	_player.down = true
	_player.running = false
	_player.pushing = false
	_ledge.stop()
	_player.set_crouching(true)      # (a low shape)


## Thrown that way with something as low as a deck before him, he starts over its edge, and no faster than that he lands on it.
## He is seen to follow. Gives back how fast he goes.
func swing_over(push: Vector3) -> Vector3:
	var feet := _mover.global_position
	var way := _player.frame().basis.inverse() * push
	var ahead := Vector3(way.x, 0.0, way.z).limit_length(_tuning.swung_ahead)
	var sizing := _player.local.sizing
	if sizing.fits(feet + ahead, _player.size):
		return push
	for i in range(1, SWINGS + 1):
		var up := Vector3.UP * _tuning.swung_up * i / SWINGS
		if sizing.fits(feet + up, _player.size) and sizing.fits(feet + up + ahead - Vector3.UP * PlayerSize.LIFTED, _player.size):      # (his feet clear it)
			_player.shift_to(feet + up)
			_player.lag.add(-up, _tuning.swung_up)
			_player.velocity = Vector3.ZERO
			return (push + Vector3.UP * maxf(0.0, 1.0 - push.y)).limit_length(_tuning.swung_speed)
	return push


func step(delta: float, intent: PlayerIntent) -> void:
	if _ledge.climbs():
		_ledge.step(delta)
		_fall = 0.0
		return
	if _player.ride != null:
		_mind_the_beams()
	else:
		_mind_the_wheels()
	if _player.ride != _rides:
		_listen_to(_player.ride)
	_looks_for_rails = (_looks_for_rails + 1) % 120
	if _looks_for_rails == 1:
		_pass_the_rails()
	_way = (Basis(Vector3.UP, _player.yaw) * Vector3(intent.move.x, 0.0, intent.move.y)).limit_length(1.0)
	var grounded := _player.on_floor
	if _player.floating:
		_float(delta)
		return
	if _player.down:
		_lie(delta, grounded)
	else:
		_crouch(intent.crouch)
		_player.running = intent.run and _way.length() > 0.1 and not _player.crouching
		_steer(delta, grounded, intent.pace)
	_bump()
	_look_over(grounded)
	if not _player.down:
		_coyote = _tuning.coyote_seconds if grounded else _coyote - delta
		_jump_wait = _tuning.jump_early_seconds if intent.jump else _jump_wait - delta
		if _jump_wait > 0.0 and _jump():
			return
		if not grounded and _catches():
			return
		if grounded and _mover.velocity.y <= 0.0:
			_jumped = false
			_ledge.step_up(_way, delta)
	if not grounded or _mover.velocity.y > 0.0 or _hangs > 0:      # (wedged he still weighs something: he falls when the gap opens)
		_mover.velocity.y = maxf(_mover.velocity.y - _tuning.gravity * delta, -_tuning.most_fall)
		_fall = maxf(_fall, -_mover.velocity.y)
	_move()


func _float(delta: float) -> void:
	_player.running = false
	tiptoe = 0.0
	if _player.down:
		_way = Vector3.ZERO
		_down_left -= delta
		_player.down = _down_left > 0.0
	else:
		_crouch(false)
	lift.step(delta, _way)
	_bump()
	_fall = 0.0
	_move()


## Now and then is enough: his eyes ease there.
func _look_over(grounded: bool) -> void:
	_peeks += 1
	if _player.down or _player.crouching or not grounded:
		tiptoe = 0.0
	elif _peeks % 12 == 0:
		tiptoe = _ledge.over_the_wall()


func _move() -> void:
	var wanted := _mover.velocity
	_mover.move_and_slide()
	var stands := _mover.is_on_floor() and _mover.velocity.y <= 0.1 and not _player.floating
	var held := _player.holds_on or _player.is_held()      # (from a rope, in a friend's hands)
	if stands or _player.floating or held or absf(_mover.global_position.y - _hangs_at) > HANGS:
		_hangs = 0
		_hangs_at = _mover.global_position.y
	else:
		_hangs += 1
	if _hangs > WEDGED:              # (in a gap narrower than he is: that holds him like a floor)
		stands = true
		_fall = 0.0
	_player.pushing = false
	for i in _mover.get_slide_collision_count():
		var hit := _mover.get_slide_collision(i)
		if not _player.down and _way.length() > 0.3 and hit.get_normal().y < FLAT and hit.get_normal().dot(_way) < -0.4 \
				and LooseThing.of(hit.get_collider() as Node) != null:
			_player.pushing = true
	if _player.pushing:              # (what he walks at, for whoever moves the thing: the host)
		_mover.velocity = Vector3(wanted.x, _mover.velocity.y, wanted.z)
	var lands := stands and not _player.on_floor
	_player.on_floor = stands
	_change_frame()                  # (first: how hard he lands depends on what he lands on)
	if lands:
		_land(Vector2(_mover.velocity.x, _mover.velocity.z).length())
	if stands:
		_mover.velocity.y = 0.0
		_fall = 0.0


func _land(speed: float) -> void:
	_player.look.land(_fall)
	_player.local.view.dip(_fall)
	if speed > _tuning.tumbles_from or _fall > _tuning.falls_from:
		fall(_seconds_down(maxf(speed, _fall)), &"landing" if _fall > _tuning.falls_from else &"speed")
	if _fall > _tuning.falls_from:
		Net.ask_host(_player, &"ask_landed", [_fall])


func _seconds_down(speed: float) -> float:
	return _tuning.down_least + _tuning.down_each * speed


# --- On his feet --------------------------------------------------------------------------------------------------------------

func _steer(delta: float, grounded: bool, pace: float) -> void:
	var speed := _tuning.run_speed if _player.running else _tuning.walk_speed
	if _player.crouching:
		speed = _tuning.crouch_speed
	speed *= pace
	var hands := Hands.of(_player)
	if hands != null:                # (what he carries or drags)
		speed *= hands.pace()
	var to := _way * speed
	var flat := Vector3(_mover.velocity.x, 0.0, _mover.velocity.z)
	if grounded:
		flat = flat.move_toward(to + _staggers(delta), _tuning.acceleration * delta)
	else:
		flat += _thrown() * delta
		if _way.length() > 0.1 and flat.dot(_way) < speed:
			flat += _way * _tuning.air_acceleration * delta
	_mover.velocity.x = flat.x
	_mover.velocity.z = flat.z


## On the deck he stands firm, up to a point. Braking hard makes him stumble a step or two before he catches himself; not if
## he holds on to something.
func _staggers(delta: float) -> Vector3:
	var pull := _thrown()
	var over := maxf(0.0, pull.length() - _tuning.stands_firm)
	_braced = move_toward(_braced, 1.0 if over > 0.0 else 0.0, delta / (_tuning.braces_in if over > 0.0 else _tuning.eases_in))
	if _player.holds_on:
		return Vector3.ZERO
	return pull.normalized() * minf(over * _tuning.stagger, _tuning.stagger_most) * (1.0 - _braced)


## What a truck has for hands to hold (its rails and posts, each a body of its own in the world) stops nobody: he walks,
## jumps and climbs through it as if it were not there. Looked for once a second.
func _pass_the_rails() -> void:
	for rail: Node in _player.get_tree().get_nodes_in_group(HandRail.GROUP):
		var body := rail as PhysicsBody3D
		if body != null and body.get_parent() is Ride and body not in _mover.get_collision_exceptions():
			_mover.add_collision_exception_with(body)
			_ledge.ignore(body)


func _listen_to(ride: Ride) -> void:
	if is_instance_valid(_rides) and _rides.tossed.is_connected(_tossed):
		_rides.tossed.disconnect(_tossed)
	_rides = ride
	if ride != null:
		ride.tossed.connect(_tossed)


## The deck dropped away under him (Ride.tossed): so many metres a second. Holding on, he stays, and it costs him. Holding
## nothing he is thrown up, and from thrown_tumbles on off his feet: he tumbles to the nearer side, over a low wall.
func _tossed(speed: float) -> void:
	if _player.ride != _rides or _player.seat != null or _player.ghost or _player.floating or _player.down or _ledge.climbs() or not _player.on_floor:
		return
	if _player.holds_on:
		_player.local.strength.change(speed * _tuning.held_through)
		_player.local.view.dip(speed * 2.0)
		return
	var side := signf(_player.in_frame().origin.x) if absf(_player.in_frame().origin.x) > 0.05 else (1.0 if randf() < 0.5 else -1.0)
	var push := Vector3(side * _tuning.thrown_out, speed, 0.0) + _thrown() * 0.1
	_player.on_floor = false
	_coyote = 0.0
	if speed < _tuning.thrown_tumbles:
		_mover.velocity += Vector3(0.0, speed, 0.0)
		return
	push = _player.frame().basis.inverse() * swing_over(_player.frame().basis * push)
	_mover.velocity += push
	fall(_seconds_down(speed), &"bump")


## In the air nothing holds him: what he was on brakes, and he flies on.
func _thrown() -> Vector3:
	return Vector3(_player.ride.felt.x, 0.0, _player.ride.felt.z) if _player.ride != null else Vector3.ZERO


## Others are soft: whoever walks into one shoves him along, and nobody ever stands inside somebody. Every machine moves
## only its own player, away from where it sees the others, so it works from deck to deck and over a late line.
func _bump() -> void:
	if _flies(_player):
		return
	var into := _player.frame().basis.inverse()
	for other: Player in Player.everyone:
		if other == _player or other.seat != null or _player.is_held_by(other) or other.is_held_by(_player) or _flies(other):
			continue
		var from := into * (_player.place().origin - other.place().origin)
		var apart := Vector3(from.x, 0.0, from.z)
		if from.y > other.body_height() or from.y < -_player.body_height() or apart.length() > _tuning.radius + other.tuning.radius:
			continue
		var out := apart.normalized() if apart.length() > 0.01 else Vector3.RIGHT * signf(_player.slot - other.slot + 0.5)
		var inside := _tuning.radius + other.tuning.radius - apart.length()
		if _way.dot(out) < -0.3:
			inside -= _tuning.shoves_run if _player.running else _tuning.shoves_walk
		var least := minf(inside * _tuning.springs_apart, _tuning.shoved_most)
		var goes := _mover.velocity.dot(out)
		if goes < least:
			_mover.velocity += out * (least - goes)


## Out, and in the air: thrown out of somebody's arms he goes where he is thrown, not aside.
func _flies(who: Player) -> bool:
	return who.down and not who.on_floor


func _crouch(wanted: bool) -> void:
	if wanted == _player.crouching or _player.local.sizing.settling > 0:
		return
	if wanted or not _mover.test_move(_mover.global_transform, Vector3.UP * (_tuning.height - _tuning.crouch_height)):
		_player.set_crouching(wanted)


## In the air after a jump, going at an edge his hands reach, he has it: so a jump a little early or a little late still gets
## him up. (Stepping off a kerb he climbs nothing.)
func _catches() -> bool:
	_looks = (_looks + 1) % 3            # (now and then is enough)
	if _looks != 0 or not _jumped or _way.length() < 0.3 or _player.is_held() or _player.holds_on or _mover.velocity.y > _tuning.jump_speed * 0.6:
		return false
	return _ledge.grab(_way, true)


## Returns true when he pulls himself up instead.
func _jump() -> bool:
	if _way.length() > 0.3 and _ledge.grab(_way):
		_jump_wait = 0.0
		return true
	if _coyote > 0.0:
		_jump_wait = 0.0
		_coyote = 0.0
		_mover.velocity.y = _tuning.jump_speed
		_player.on_floor = false
		_jumped = true
		Audio.play(&"jump", _player.global_position)
	return false


# --- On his back ---------------------------------------------------------------------------------------------------------------

func _lie(delta: float, grounded: bool) -> void:
	var flat := Vector3(_mover.velocity.x, 0.0, _mover.velocity.z)
	flat += _thrown() * delta
	if grounded:
		flat = flat.move_toward(Vector3.ZERO, _tuning.tumble_drag * delta)
	_mover.velocity.x = flat.x
	_mover.velocity.z = flat.z
	_down_left -= delta
	if _down_left <= 0.0 and (grounded and flat.length() < SLOW or _player.is_held()):      # (nobody keeps him down by holding him up)
		_player.down = false
		_player.local.sizing.make_room(_player.size)      # (out of a gap he doesn't fit in)


# --- From Ride to Ride, and off ------------------------------------------------------------------------------------------------------

## He is measured from what he stands on. With a foot on two of them, he stays with his own.
func _change_frame() -> void:
	if _player.ride != null and (_player.ride.is_tipped() or (not _player.on_floor and _player.has_left(_tuning.radius))):
		_player.change_to(null)
		return
	if not _mover.is_on_floor():
		return
	var onto: Ride = null
	for i in _mover.get_slide_collision_count():
		var hit := _mover.get_slide_collision(i)
		if hit.get_normal().y > FLAT:
			var under := Ride.of(hit.get_collider())
			if under == _player.ride:
				return
			onto = under
	if onto == null or onto.is_tipped():
		return
	_player.change_to(onto)
	var speed := Vector2(_mover.velocity.x, _mover.velocity.z).length()
	if speed > _tuning.tumbles_from:      # (it drove off under him)
		fall(_seconds_down(speed), &"ride")


## Riding, he may hit what is driven under or past.
func _mind_the_beams() -> void:
	var ride := _player.ride
	if absf(ride.forward_speed()) < _tuning.truck_hits_from or not _in_the_way(_player.place().origin):
		return
	var speed := ride.velocity.length()
	_player.change_to(null)
	_mover.velocity = Vector3.UP * 1.5 - ride.velocity * 0.1
	fall(_seconds_down(speed), &"beam")


## On the ground, the truck may hit him, and the trailer after it.
func _mind_the_wheels() -> void:
	for ride: Ride in Ride.all:
		if ride.velocity.length() > _tuning.truck_hits_from:
			_mind(ride)


func _mind(ride: Ride) -> void:
	var at := ride.global_transform.affine_inverse() * _player.global_position
	if at.y > ride.deck_height or at.y < -_tuning.height or not ride.deck.holds(at, _tuning.radius + 0.1):
		return
	var away := (at - ride.deck.nearest_to(at, _player.body_height())) * Vector3(1.0, 0.0, 1.0)
	if away.length() > _tuning.radius + 0.1:
		return
	var out := ride.global_basis * (away.normalized() if not away.is_zero_approx() else Vector3(signf(at.x), 0.0, 0.0))
	var goes := ride.velocity_at(_player.global_position)
	var hits := goes.dot(out) - maxf(0.0, _mover.velocity.dot(out))      # (its own going: running into its side is no blow)
	if hits < _tuning.truck_hits_from:
		return
	var aside := ride.global_basis.x * signf(at.x) * 3.0
	_mover.velocity = goes + aside + Vector3.UP * 3.0
	_player.on_floor = false
	fall(_seconds_down(hits), &"truck")


## He gets out of the cab: beside his door, or on the other side, or onto the deck when both are blocked.
func climb_out(from: Seat) -> void:
	var truck := _player.ride
	for side: float in [1.0, -1.0]:
		for higher: float in [0.15, 0.6]:
			var at := Vector3(from.way_out.x * side, from.way_out.y + higher, from.way_out.z)
			if not _in_the_way(truck.global_transform * at):
				_player.put_on(truck, Transform3D(Basis.IDENTITY, at))
				_player.change_to(null)
				_player.on_floor = false
				return
	_player.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height + 0.05, 0.0)))


## Whether something of the world is where he would stand (his feet and his edges don't count).
func _in_the_way(feet: Vector3) -> bool:
	var slim := CapsuleShape3D.new()
	slim.radius = _tuning.radius * 0.7
	slim.height = _tuning.crouch_height
	_around.shape = slim
	_around.collision_mask = Layers.WORLD
	_around.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (_tuning.height - slim.height * 0.5 - 0.05))
	return not _player.get_world_3d().direct_space_state.intersect_shape(_around, 1).is_empty()
