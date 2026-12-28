class_name Player
extends Traveller
## Somebody in the crew. Players makes one for everybody, on every machine; Player.create() makes one alone.
##   local:   this machine's own player: LocalPlayer reads the controls, moves him and shows his view.
##   puppet:  a friend, played on another machine: PuppetPlayer follows the states that arrive.
## This node is where he really is (his feet), also while he rides on something: see Traveller. yaw, velocity and in_frame()
## are measured from what he stands on; true_velocity() and facing() are the world's.

signal dressed                      ## he wears something else now
signal spent_changed(on: bool)      ## every machine: his strength is gone and his hands open; or he has enough back to hold on again
signal breath(amount: float)        ## every machine: he breathes in, this hard (0: at ease, never sent; 1: all in). For the sound

enum Flag { CROUCHING = 1, RUNNING = 2, DOWN = 4, IN_AIR = 8, PUSHING = 16, HOLDS_WHEEL = 32, HANDBRAKE = 64, FLOATING = 128, SPENT = 256 }

## What is seen of him: a scene with a PlayerLook.
const LOOK := "res://cast/player_figure.tscn"
const TUNING: PlayerTuning = preload("res://characters/player_tuning.tres")     ## everybody's; his own is `tuning`

static var everyone: Array[Player] = []     ## who has a body here (ghosts have none)

var tuning := TUNING.duplicate() as PlayerTuning     ## as big as he is now: resize() keeps it so
var slot := 0                       ## player 1 is slot 0
var authority := Net.HOST           ## NetPlayer.id of whoever plays him

var yaw := 0.0
var pitch := 0.0
var velocity: Vector3:
	get: return mover.velocity
	set(value): mover.velocity = value
var on_floor := false
var crouching := false
var running := false
var pushing := false                ## he walks into something loose; velocity is what he would walk
var down := false                   ## on his back
var floating := false               ## lift(): on his way up
var ghost := false                  ## dead: no body, he hangs about the truck and watches
var size := 1.0
var strength := 1.0                 ## what he has left in his arms, 0 to 1: PlayerStrength. Nothing on the screen shows it
var spent := false                  ## none: he holds nothing big and no rail until he has tuning.grabs_again back
var steals := false                 ## host, while something hears that he uses it: a hand out, so he doesn't pay
var outfit: Outfit
var holds_on := false               ## to something of what he rides on: braking doesn't move him
var seat: Seat = null
var controls := TruckControls.new() ## what he does with the truck's, in the cab

var local: LocalPlayer = null       ## one of these two
var puppet: PuppetPlayer = null
var look: PlayerLook
var lag := PlayerLag.new()
var contact: PlayerContact

var _capsule := CapsuleShape3D.new()
var _times_put := 0                       ## how often he was put somewhere: then he doesn't glide there

@onready var mover: CharacterBody3D = $Body
@onready var _shape: CollisionShape3D = $Body/Shape


## Add it to the scene, then place it.
static func create(for_slot: int, played_by := Net.HOST, on_this_machine := true) -> Player:
	var player := (load("res://characters/player.tscn") as PackedScene).instantiate() as Player
	player.slot = for_slot
	player.authority = played_by
	player.is_mine = on_this_machine
	player.name = "Player%d" % played_by
	return player


## Whose body this is. Null: nobody's.
static func of(hit: Node) -> Player:
	return hit.get_parent() as Player if hit is CharacterBody3D else null


func _enter_tree() -> void:
	everyone.append(self)


func _exit_tree() -> void:
	everyone.erase(self)


func _ready() -> void:
	body = mover
	contact = PlayerContact.new(mover)
	_shape.shape = _capsule
	set_crouching(false)
	yaw = global_rotation.y
	super()
	look = (load(LOOK) as PackedScene).instantiate() as PlayerLook
	look.top_level = true
	add_child(look)
	look.setup(self)
	outfit = Outfit.for_slot(slot)
	Net.player_ready.connect(_tell_newcomer)
	add_child(Synced.make(authority))
	if is_mine:
		local = LocalPlayer.new()
		add_child(local)
		local.setup(self)
	else:
		puppet = PuppetPlayer.new(self)


func _physics_process(delta: float) -> void:
	begin_step()
	contact.step()
	lag.begin_step(tuning.catches_up, delta)
	if local != null:
		local.step(delta)
	else:
		puppet.step()
	if pushing and Net.is_host():
		contact.push(velocity)
	end_step(delta)


func _process(delta: float) -> void:
	look.resize(size)
	look.pose(shown_transform(), delta)


# --- For everybody ------------------------------------------------------------------------------------------------------

## Where he looks, in the world.
func looks() -> Basis:
	var own := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	return frame().basis * own


func facing() -> Vector3:
	return -looks().z


func eyes() -> Vector3:
	return place().origin + frame().basis * (Vector3.UP * eye_height() + leaning())


## In a seat his eyes are a little ahead of where he sits, seen from what he is on.
func leaning() -> Vector3:
	return Vector3.BACK * seat.leans if seat != null else Vector3.ZERO


func eye_height() -> float:
	if seat != null:
		return tuning.seat_eyes
	if crouching or down:
		return tuning.crouch_eyes
	return tuning.eye_height + (local.movement.tiptoe if local != null else 0.0)


func body_height() -> float:
	return tuning.crouch_height if crouching or down else tuning.height


func can_act() -> bool:
	return not down and not ghost


## How spent he looks and sounds, 0 to 1: fresh he shows nothing, and all of it clearly before his hands open.
func tired() -> float:
	return clampf(inverse_lerp(tuning.tires_from, tuning.tires_fully, strength), 0.0, 1.0)


## One friend is enough to pick him up and carry him, like a thing: he is out, or small.
func can_be_carried() -> bool:
	return not ghost and seat == null and (down or size < tuning.carried_under)


## That friend has hold of him, and moves him: they are not in each other's way.
func is_held_by(other: Player) -> bool:
	var hands := Hands.of(other)
	return hands != null and hands.haul.friend == self


## Anybody has.
func is_held() -> bool:
	return everyone.any(is_held_by)


## Where he is drawn. Up a step his body is at once, and he follows.
func shown_transform() -> Transform3D:
	var at := super()
	var basis_now := ride.shown_transform().basis if ride != null else Basis.IDENTITY
	at.origin += basis_now * lag.shown()
	return at


# --- The host decides ------------------------------------------------------------------------------------------------------

## Knocks him over: push is a speed he gets, in the world.
func knock_down(seconds: float, push := Vector3.ZERO) -> void:
	if not ghost:
		Net.tell(authority, self, &"fall", [seconds, push])


## He is dead, until come_back(): nobody sees or touches him, and he hangs about the truck.
func become_ghost() -> void:
	if ghost:
		return
	_leave_everything()
	Net.tell_all(self, &"hear_ghost", [true])


## He has a body again, there: see move_to().
func come_back(on: Ride, at: Vector3, heading := NAN) -> void:
	Net.tell_all(self, &"hear_ghost", [false])
	move_to(on, at, heading)


## Puts him there at once: on a Ride, or in the world (null). at, heading (NAN: as he looks now) and speed are seen from that:
## another's are his ride, in_frame().origin, yaw and velocity. He leaves his seat, whoever has hold of him loses him, and
## what he carries comes along. Where there is no room, he gets the nearest free spot.
func move_to(on: Ride, at: Vector3, heading := NAN, speed := Vector3.ZERO) -> void:
	_leave_everything(false)
	Net.tell(authority, self, &"go_there", [on, at, heading, speed])


## How big he is, for everybody and everything: 0.5 is half. He gets there in so many seconds, once there is room.
func set_size(factor: float, seconds := 1.0) -> void:
	Net.tell(authority, self, &"grow", [factor, seconds])


## He floats up at this speed for so long, then falls. No seconds: it is over now.
func lift(speed: float, seconds: float) -> void:
	if ghost:
		return
	if seat != null and seconds > 0.0:
		Truck.here(self).seats.empty(self)
	Net.tell(authority, self, &"float_up", [speed, seconds])


## Takes this much of his strength at once (a blow), or gives it back (food, water).
func tire(amount: float) -> void:
	if not ghost and is_finite(amount):
		Net.tell(authority, self, &"lose_strength", [amount])


func refresh(amount: float) -> void:
	tire(-amount)


func _leave_everything(drops := true) -> void:
	if seat != null:
		Truck.here(self).seats.empty(self)
	var his := Hands.of(self)
	if his != null and (drops or his.heavy.thing != null or his.haul.friend != null):
		his.let_go_of_everything()
	for other: Player in everyone:
		var hands := Hands.of(other)
		if hands != null and hands.haul.friend == self:
			Net.tell_all(hands, &"has_friend", [null])


func ask_wear(packed: Variant) -> void:
	if Net.asking == authority:
		Net.tell_all(self, &"hear_outfit", [Outfit.unpacked(packed, slot).packed()])


## He came down this fast: a blow like any other.
func ask_landed(speed: float) -> void:
	if Net.asking == authority and is_finite(speed) and not ghost:
		Hits.strike(self, Vector3.DOWN * clampf(speed, 0.0, tuning.most_fall) * tuning.landing_weight)


func _tell_newcomer(id: int) -> void:
	if Net.is_host():
		Net.tell(id, self, &"hear_outfit", [outfit.packed()])
		if ghost:
			Net.tell(id, self, &"hear_ghost", [true])


# --- His own machine ----------------------------------------------------------------------------------------------------------

## Changes his colour and clothes, for everybody.
func wear(what: Outfit) -> void:
	Net.ask_host(self, &"ask_wear", [what.packed()])


## Somebody or something pulls at him, every step: how much faster he goes, in the world. On his feet, down or floating.
func pull(change: Vector3) -> void:
	if local == null or seat != null or ghost:
		return
	velocity += frame().basis.inverse() * change
	if change.y > 0.0:
		on_floor = false


func go_there(on: Ride, at: Vector3, heading: float, speed: Vector3) -> void:
	if local == null:
		return
	_times_put = (_times_put + 1) % 100
	local.movement.leave_off()
	var was := ride
	if on != null:
		put_on(on, Transform3D(Basis.IDENTITY, at))
		velocity = speed
	else:
		put_at(Transform3D(Basis.IDENTITY, at), speed)
	on_floor = false
	if is_finite(heading):
		yaw = wrapf(heading, -PI, PI)
	local.sizing.put(on != null and on != was)


func grow(factor: float, seconds: float) -> void:
	if local != null:
		local.sizing.go_to(factor, seconds)


func float_up(speed: float, seconds: float) -> void:
	if local != null:
		local.movement.lift.start(speed, seconds)


func lose_strength(amount: float) -> void:
	if local != null:
		local.strength.change(amount)

## seconds: how long he lies there.
func fall(seconds: float, push := Vector3.ZERO) -> void:
	if local == null or ghost:
		return
	if seat != null:
		Net.ask_host(Truck.here(self).seats, &"ask_get_out")
		return
	velocity += frame().basis.inverse() * push
	local.movement.fall(seconds)


## Uses the thing he looks at. The host checks that he can. quietly: he means to take it without paying.
func ask_use(what: Interactable, quietly := false) -> void:
	if Net.asking != authority or what == null or not can_act():
		return
	if Component.distance(eyes(), what) <= what.reach + tuning.reach_slack:
		steals = quietly
		what.use(self)
		steals = false


# --- On every machine ----------------------------------------------------------------------------------------------------------------

func hear_outfit(packed: Variant) -> void:
	outfit = Outfit.unpacked(packed, slot)
	look.wear(outfit)
	dressed.emit()


## His own machine says how much he has left; the others hear it with his state.
func hear_strength(left: float, is_spent: bool) -> void:
	strength = left
	if is_spent != spent:
		spent = is_spent
		spent_changed.emit(is_spent)


func hear_ghost(on: bool) -> void:
	if ghost == on:
		return
	ghost = on
	if on:
		everyone.erase(self)
	else:
		everyone.append(self)
	look.visible = not on
	_refit()
	if local != null:
		local.movement.forget()
		on_floor = false
		if on:
			local.haunt.begin()


## As big as this, now. PlayerSize goes there in steps, and the others follow.
func resize(to: float) -> void:
	size = to
	tuning.fit(TUNING, to)
	_refit()


## Moves only his body, within what he is on; where physics has it.
func shift_to(feet: Vector3) -> void:
	contact.goes_to(feet)
	mover.global_position = feet


## On the other machines: he was put somewhere, so he is there, and doesn't glide.
func has_been_put(count: int) -> void:
	if count != _times_put:
		_times_put = count
		_known = false
		_slip.stop()


# (TruckSeats)

func sit_down(where: Truck, on: Seat) -> void:
	seat = on
	crouching = false
	_refit()
	controls.clear()
	if is_mine:
		put_on(where, _on_seat())
		yaw = PI                                # (the truck's front is +Z, his is -Z)
		pitch = 0.0
		local.movement.forget()


func stand_up() -> void:
	var from := seat
	seat = null
	_refit()
	controls.clear()
	if is_mine and ride != null:
		local.movement.climb_out(from)


func _on_seat() -> Transform3D:
	return Transform3D(Basis.IDENTITY, seat.position)


func set_crouching(on: bool) -> void:
	crouching = on
	_refit()


## His shape, as he is now.
func _refit() -> void:
	_shape.disabled = seat != null or ghost
	_capsule.radius = tuning.radius
	_capsule.height = tuning.crouch_height if crouching else tuning.height
	_shape.position.y = _capsule.height * 0.5


# --- Traveller -----------------------------------------------------------------------------------------------------------------------------

func _own_velocity() -> Vector3:
	return Vector3.ZERO if seat != null else mover.velocity


func _set_own_velocity(speed: Vector3) -> void:
	mover.velocity = speed


func _settled(at: Transform3D) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at.origin)


func _turned(by: float) -> void:
	yaw = wrapf(yaw + by, -PI, PI)
	lag.turn(by)


func _set_body(at: Transform3D) -> void:
	contact.goes_to(at.origin + (Deck.origin_of(ride) if ride != null else Vector3.ZERO))
	super(at)


# --- The network ------------------------------------------------------------------------------------------------------------------------------

func net_state() -> Array:
	var flags := 0
	flags |= Flag.CROUCHING if crouching else 0
	flags |= Flag.RUNNING if running else 0
	flags |= Flag.DOWN if down else 0
	flags |= Flag.IN_AIR if not on_floor else 0
	flags |= Flag.PUSHING if pushing else 0
	flags |= Flag.HOLDS_WHEEL if controls.holds_wheel else 0
	flags |= Flag.HANDBRAKE if controls.handbrake else 0
	flags |= Flag.FLOATING if floating else 0
	flags |= Flag.SPENT if spent else 0
	var turn := Quaternion.from_euler(Vector3(pitch, yaw, 0.0))
	return [ride.number if ride != null else 0, _now.origin + lag.now, velocity, turn, flags, controls.steer if seat != null else 0.0, size, snappedf(strength, 0.01), _times_put]


func net_apply(state: Array) -> void:
	puppet.news = state


func net_between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	if a[-1] != b[-1]:                   # (he was put there)
		return a if amount < 1.0 else b
	return super(a, b, amount, seconds)
