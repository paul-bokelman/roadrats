class_name Statue
extends Thing
## The marble statue: a heavy Thing (things/defs/statue_body.tres), so it rides, slides, falls off, is dragged by one and
## carried by two as every heavy thing. Its own: it is top-heavy, so a bend rocks it and a hard one tips it over; a hard
## blow snaps off the piece nearest to it, which lies there as a Thing of its own; and from beside a Ride it is heaved
## back up and stood upright. The host decides; everybody sees it.

signal cracked(strength: float)       ## every machine: a blow it felt. 0 to 1
signal broke(piece: StringName)       ## every machine: that piece snapped off
signal lost                           ## host: it fell where nobody comes (fall_for_good)

const PIECES: Array[StringName] = [&"statue_arm_point", &"statue_arm_hip", &"statue_head"]      ## in the order they go when nothing says which
const HELPERS_EVERY := 30             ## steps between two looks at who helps heave it
const SHOVES_EVERY := 0.7             ## seconds between two shoves of those who heave it, as seen
const PARTS: Dictionary[StringName, String] = {&"statue_arm_point": "ArmPoint", &"statue_arm_hip": "ArmHip", &"statue_head": "Head"}

var numbers: StatueTuning             ## tuning, as what it is
var pieces_off: Array[StringName] = []
var mount: Ride = null                ## where it belongs: heaved up, it goes to its place on that
var is_lost := false
var last_blow := 0.0                  ## host: how hard the last one was that it felt (metres a second)

var _heave: Heave
var _lifts := false                   ## it is on its way up
var _pull := 0.0                      ## 1: where it lay, 0: in its place
var _pulled_from := Transform3D.IDENTITY
var _heaved_by: Player = null          ## host: who began it
var _heaved_from := Vector3.ZERO      ## host: where it lay, in the world: who stands there still helps as it goes up
var _helping: Array[Player] = []      ## host: who heaves now
var _heave_looks := 0
var _shoves_left := 0.0               ## host: seconds until they put their backs into it again
var _went := Vector3.ZERO             ## its speed one step ago
var _hit := Vector3.ZERO             ## speed lost in the blow that is going on
var _hit_steps := 0
var _hit_at: Array[Vector3] = []     ## where it touched as that began, seen from itself
var _tumble := 0.0                    ## the blows of the fall that is going on, added up (metres a second)
var _tumble_left := 0.0               ## seconds until the next blow is another fall
var _tumble_took := 0                 ## pieces this fall has taken
var _quiet := 0.2                     ## seconds until a blow counts again
var _rode: Ride = null                ## what it was on a step ago
var _fall_speed := 0.0                ## how fast it went as it came off
var _fall_left := 0.0                 ## seconds until it lands


## What somebody looks at to heave it up: asked as he looks, so nothing looks every step.
class Heave extends Interactable:
	var statue: Statue

	func can_use(by: Node) -> bool:
		return super(by) and statue.can_heave()


func _ready() -> void:
	numbers = tuning as StatueTuning
	super()
	solid.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	solid.center_of_mass = numbers.mass_middle
	_heave = Heave.new()
	_heave.name = "Heave"
	_heave.statue = self
	var middle := Marker3D.new()            # (reach is measured to its middle, whichever way it lies: from its foot a man at its head would be too far)
	middle.name = "Middle"
	middle.position = Vector3(0.0, numbers.reach_height, 0.0)
	add_child(middle)
	_heave.seen_at = middle
	_heave.prompt = "Heave it up"
	_heave.reach = numbers.heave_reach
	solid.add_child(_heave)
	_heave.used.connect(func(by: Node) -> void: heave(by as Player))
	Net.player_ready.connect(func(id: int) -> void:
		if Net.is_host():
			Net.tell(id, self, &"show_pieces", [pieces_off.map(func(piece: StringName) -> String: return String(piece))]))


# --- For everybody ------------------------------------------------------------------------------------------------------

## On its way back up.
func is_heaved() -> bool:
	return _lifts


## Upright, on whatever it is on.
func stands() -> bool:
	return in_frame().basis.y.y >= numbers.stands_from


func is_whole() -> bool:
	return pieces_off.is_empty()


## Where its foot stands on a Ride, seen from that: its place on its mount, the middle of any other.
func place_on(one: Ride) -> Transform3D:
	return Transform3D(Basis.IDENTITY, (numbers.stands_at if one == mount else Vector3.ZERO) + Vector3(0.0, one.deck_height + 0.01, 0.0))


## Where a rope lies on it (Lashing): round his belly under his arms, one across his front, the next across his back.
func lash_points(rope: int) -> PackedVector3Array:
	var z := 0.37 if rope % 2 == 0 else -0.37
	return PackedVector3Array([Vector3(0.43, 1.1, 0.0), Vector3(0.28, 1.13, z), Vector3(-0.28, 1.13, z), Vector3(-0.43, 1.1, 0.0)])


## Whether somebody beside it could heave it up now: it lies or stands somewhere else than in its place, near enough.
func can_heave() -> bool:
	if _lifts or is_lost or held_by != null or solid.freeze and is_mine:
		return false
	if ride != null and stands() and (mount == null or ride == mount):
		return false
	return _heave_onto() != null


func _heave_onto() -> Ride:
	var all: Array[Ride] = []
	if mount != null:
		all.append(mount)
	else:
		all.assign(Ride.all)
	var best: Ride = null
	var nearest := numbers.heave_within
	for one: Ride in all:
		if not is_instance_valid(one) or one.is_tipped():
			continue
		var off := place().origin.distance_to(one.global_transform * place_on(one).origin)
		if off < nearest:
			nearest = off
			best = one
	return best


## Tall as it is, it has left as soon as its weight is past the edge, though its foot is still on: its body is where the
## deck has no ground beside it, and would hang down through the road.
func has_left(margin: float) -> bool:
	if super(margin):
		return true
	return not _lifts and not solid.freeze and not _weight_is_over(ride, _body_at() * numbers.mass_middle, margin)


## at: seen from that Ride.
func _weight_is_over(one: Ride, at: Vector3, margin: float) -> bool:
	if one.deck.holds(at, margin):
		return true
	for other: Deck in one.deck.beside:
		if not other.ride.is_tipped() and other.holds(at, margin):
			return true
	return false


## Leaning on a Ride from beside it, it is not on it.
func change_to(onto: Ride) -> void:
	if onto == null or _lifts or _weight_is_over(onto, onto.global_transform.affine_inverse() * (place() * numbers.mass_middle), 0.0):
		super(onto)


# --- Heaved back up (host) -----------------------------------------------------------------------------------------------------

## by: who began it. Whoever stands near lends a hand, and it goes the faster. False: it can't be done from here.
func heave(by: Player = null) -> bool:
	if not is_mine or not can_heave():
		return false
	var onto := _heave_onto()
	_heaved_by = by
	_heaved_from = place().origin
	_helping = _helpers(by)
	for hands: Hands in holders.duplicate():
		Net.tell_all(hands, &"has_heavy", [null])
	solid.freeze = true
	_lifts = true
	change_to(onto)
	_pulled_from = _body_at()
	_pull = 1.0
	_fall_left = 0.0
	stir()
	return true


## Who heaves: whoever began it, and everybody on his feet near it. They may come and go while it rises.
func _helpers(by: Player) -> Array[Player]:
	var out: Array[Player] = []
	for one: Player in Player.everyone:
		var feet := one.place().origin
		if one == by or not one.down and not one.spent and one.seat == null and minf(feet.distance_to(place().origin), feet.distance_to(_heaved_from)) < numbers.helpers_within:
			out.append(one)
	return out


## How many heave, as the tuning counts them: one at least, four at most.
func heaving() -> int:
	return clampi(_helping.size(), 1, numbers.heave_seconds.size())


## Stood up first, lifted, then pushed on: so it clears the side of the deck.
func _heave_up(delta: float) -> void:
	begin_step()
	_heave_looks = (_heave_looks + 1) % HELPERS_EVERY
	if _heave_looks == 0:
		_helping = _helpers(_heaved_by if is_instance_valid(_heaved_by) else null)
	_shoves_left -= delta
	if _shoves_left <= 0.0:
		_shoves_left = SHOVES_EVERY
		Net.tell_all(self, &"shoved", [_helping.map(func(one: Player) -> int: return one.authority)])
	var seconds := numbers.heave_seconds[heaving() - 1]
	for one: Player in _helping:
		if is_instance_valid(one):
			one.tire(numbers.tires_heaving[heaving() - 1] * delta / seconds)
	_pull = move_toward(_pull, 0.0, delta / seconds)
	var done := 1.0 - _pull
	var to := place_on(ride)
	var at := Transform3D(_pulled_from.basis.orthonormalized().slerp(to.basis, smoothstep(0.0, 0.6, done)), _pulled_from.origin.lerp(to.origin, smoothstep(0.3, 1.0, done)))
	at.origin.y = lerpf(_pulled_from.origin.y, to.origin.y, smoothstep(0.0, 0.6, done)) + sin(PI * done) * numbers.heave_high
	_set_body(at)
	end_step(delta)
	_synced.rested = false
	if _pull <= 0.0:
		_lifts = false
		solid.freeze = false
		solid.linear_velocity = Vector3.ZERO
		solid.angular_velocity = Vector3.ZERO
		_went = Vector3.ZERO
		_quiet = 0.5
		stir()


# --- Every step ------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_mine and _lifts:
		_heave_up(delta)
		return
	super(delta)
	if is_mine and held_by == null:
		_feel_falls(delta)
		_feel_blows(delta)


func _turned(by: float) -> void:
	super(by)
	_quiet = maxf(_quiet, 0.2)             # (its speed is counted from something else now: no blow)


func fly(velocity: Vector3, turning: Vector3, by: Player) -> void:
	super(velocity, turning, by)
	_went = velocity
	_quiet = maxf(_quiet, 0.1)


# --- Blows (host) ----------------------------------------------------------------------------------------------------------------

## Off what it rode on, and not by anybody's hands: a moment later it lands, as hard as the rig went. (What its body feels
## in that moment says nothing: it is measured from something else, and lies half on the deck still.)
func _feel_falls(delta: float) -> void:
	var was := _rode
	_rode = ride
	if was != null and ride == null and holders.is_empty() and is_instance_valid(was):
		_fall_speed = was.velocity_at(place().origin).length()      # (the rig's: its own foot kicks out as it goes over, and says nothing)
		_fall_left = numbers.fall_seconds if _fall_speed >= numbers.cracks_from else 0.0      # (off a rig that stands, the ground says how hard)
	if _fall_left <= 0.0:
		return
	_fall_left -= delta
	if _fall_left > 0.0:
		return
	last_blow = _fall_speed
	_quiet = numbers.knock_every
	Net.tell_all(self, &"crack", [clampf(inverse_lerp(0.0, numbers.fall_breaks_two_from, _fall_speed), 0.3, 1.0)])
	if _fall_speed >= numbers.fall_breaks_from:
		_snap(_lowest_piece())
	if _fall_speed >= numbers.fall_breaks_two_from:
		_snap(_lowest_piece())


## The piece still on it that is nearest the ground.
func _lowest_piece() -> StringName:
	var best := &""
	var lowest := INF
	for piece: StringName in PIECES:
		var high := (place() * _shape_of(piece).position).y
		if piece not in pieces_off and high < lowest:
			lowest = high
			best = piece
	return best


## One blow is spread over several steps: it counts as a whole; and one fall is several blows (its foot, then the length of
## it): they add up. In somebody's hands only what he doesn't do himself counts:
## dragged, a drop; carried, nothing.
func _feel_blows(delta: float) -> void:
	_quiet -= delta
	_tumble_left -= delta
	if _tumble_left <= 0.0:
		_tumble = 0.0
		_tumble_took = 0
	var now_speed := solid.linear_velocity
	var lost := now_speed - _went
	_went = now_speed
	if holders.size() == 1:
		lost = Vector3(0.0, lost.y, 0.0)
	if _quiet > 0.0 or solid.freeze or holders.size() > 1:
		_hit = Vector3.ZERO
		_hit_steps = 0
		return
	var goes_on := lost.length() > numbers.blow_from
	if goes_on:
		if _hit_steps == 0:
			_hit_at = _touched()
		_hit += lost
		_hit_steps += 1
	if _hit_steps == 0 or goes_on and _hit_steps < numbers.blow_steps:
		return
	var knock := _hit.length()
	_hit = Vector3.ZERO
	_hit_steps = 0
	if knock < numbers.cracks_from:
		return
	_tumble += knock
	_tumble_left = numbers.tumbles
	last_blow = _tumble
	_quiet = numbers.blow_gap
	Net.tell_all(self, &"crack", [clampf(inverse_lerp(numbers.cracks_from, numbers.breaks_two_from, _tumble), 0.05, 1.0)])
	while _tumble_took < 2 and _tumble >= (numbers.breaks_from if _tumble_took == 0 else numbers.breaks_two_from):
		_tumble_took += 1
		_snap(_piece_near(_hit_at))


## Where it touches something now, seen from itself.
func _touched() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var state := PhysicsServer3D.body_get_direct_state(solid.get_rid())
	if state == null:
		return out
	var into := solid.global_transform.affine_inverse()
	for i in state.get_contact_count():
		out.append(into * state.get_contact_local_position(i))
	return out


## Something hit it (Hits.strike): a punch is nothing to marble; a boulder thrown hard takes a piece, the one facing it.
func knock(impulse: Vector3, by: Player = null) -> void:
	super(impulse, by)
	_went = solid.linear_velocity
	var blow := impulse.length()
	if not is_mine or blow < numbers.struck_from or _quiet > 0.0:
		return
	_quiet = numbers.knock_every
	Net.tell_all(self, &"crack", [clampf(inverse_lerp(numbers.struck_from, numbers.struck_breaks * 2.0, blow), 0.05, 1.0)])
	if blow >= numbers.struck_breaks:
		var from := place().basis.orthonormalized().inverse() * -impulse.normalized()
		_snap(_piece_near([numbers.mass_middle + Vector3(0.0, 0.4, 0.0) + from * 0.6]))


## The piece still on it that is nearest to one of these places; none near: the next in order. &"": all are gone.
func _piece_near(places: Array[Vector3]) -> StringName:
	var best := &""
	var nearest := numbers.reaches
	for piece: StringName in PIECES:
		if piece in pieces_off:
			continue
		if best == &"":
			best = piece
		var at := _shape_of(piece).position
		for one: Vector3 in places:
			if one.distance_to(at) < nearest:
				nearest = one.distance_to(at)
				best = piece
	return best


func _shape_of(piece: StringName) -> CollisionShape3D:
	return solid.get_node("Solid" + PARTS[piece]) as CollisionShape3D


## Host: that piece comes off, and lies there as a thing of its own.
func _snap(piece: StringName) -> void:
	if piece == &"" or piece in pieces_off:
		return
	var shape := _shape_of(piece)
	var out := shape.position - numbers.mass_middle
	out = Vector3(out.x, 0.0, out.z).normalized() + Vector3.UP * 0.5
	var at := in_frame() * shape.transform
	var velocity := solid.linear_velocity + in_frame().basis.orthonormalized() * out * numbers.flies
	Net.tell_all(self, &"snap", [String(piece)])
	var things := Things.here(self)
	if things != null:
		var thing := things.put_out(piece, at.orthonormalized(), velocity, ride)
		thing.solid.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))


## Host: it fell where nobody comes. Gone for good.
func fall_for_good() -> void:
	if is_lost:
		return
	is_lost = true
	lost.emit()


# --- On every machine --------------------------------------------------------------------------------------------------------------

## Those who heave it up put both hands to it: seen by everybody, themselves too.
func shoved(who: Array) -> void:
	for player: Player in Player.everyone:
		var hands := Hands.of(player)
		if player.authority in who and hands != null:
			hands.motion.start(HandsMotion.Move.FLING, HandsMotion.BOTH, Hands.RIGHT)


func crack(strength: float) -> void:
	ThingBurst.at(self, middle(), ThingDef.Stuff.STONE, strength)
	cracked.emit(strength)


func snap(piece: String) -> void:
	var id := StringName(piece)
	if id in pieces_off:
		return
	_take_off(id)
	var at := global_transform * _shape_of(id).position
	ThingBurst.at(self, at, ThingDef.Stuff.STONE, 1.0)
	Audio.break_up(&"stone", at)
	broke.emit(id)


## A newcomer: as it is now.
func show_pieces(off: Array) -> void:
	for piece: String in off:
		if StringName(piece) not in pieces_off:
			_take_off(StringName(piece))


func _take_off(piece: StringName) -> void:
	pieces_off.append(piece)
	var part := look.find_child(PARTS[piece], true, false) as Node3D
	if part != null:
		part.hide()
	_shape_of(piece).set_deferred(&"disabled", true)
