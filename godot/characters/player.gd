class_name Player
extends Traveller
## Somebody in the crew. Players makes one for everybody, on every machine; Player.create() makes one alone.
##   local:   this machine's own player: LocalPlayer reads the controls, moves him and shows his view.
##   puppet:  a friend, played on another machine: PuppetPlayer follows the states that arrive.
## This node is where he really is (his feet), also while he rides on something: see Traveller. yaw, velocity and in_frame()
## are measured from what he stands on; true_velocity() and facing() are the world's.

enum Flag { CROUCHING = 1, RUNNING = 2, DOWN = 4, IN_AIR = 8, PUSHING = 16, HOLDS_WHEEL = 32, HANDBRAKE = 64 }

## What is seen of him: a scene with a PlayerLook. The one place to change it for the real model.
const LOOK := "res://characters/look/stand_in_look.tscn"

static var everyone: Array[Player] = []     ## who has a body here

var tuning: PlayerTuning = preload("res://characters/player_tuning.tres")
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
var holds_on := false               ## to something of what he rides on: braking doesn't move him
var seat: Seat = null
var controls := TruckControls.new() ## what he does with the truck's, in the cab

var local: LocalPlayer = null       ## one of these two
var puppet: PuppetPlayer = null
var look: PlayerLook

var _capsule := CapsuleShape3D.new()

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
	_shape.shape = _capsule
	set_crouching(false)
	yaw = global_rotation.y
	super()
	look = (load(LOOK) as PackedScene).instantiate() as PlayerLook
	look.top_level = true
	add_child(look)
	look.setup(self)
	add_child(Synced.make(authority))
	if is_mine:
		local = LocalPlayer.new()
		add_child(local)
		local.setup(self)
	else:
		puppet = PuppetPlayer.new(self)


func _physics_process(delta: float) -> void:
	begin_step()
	if local != null:
		local.step(delta)
	else:
		puppet.step()
	if pushing and Net.is_host():
		_push()
	end_step(delta)


func _process(delta: float) -> void:
	look.pose(shown_transform(), delta)


# --- For everybody ------------------------------------------------------------------------------------------------------

## Where he looks, in the world.
func looks() -> Basis:
	var own := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	return frame().basis * own


func facing() -> Vector3:
	return -looks().z


func eyes() -> Vector3:
	return global_position + frame().basis * Vector3.UP * eye_height()


func eye_height() -> float:
	if seat != null:
		return tuning.seat_eyes
	return tuning.crouch_eyes if crouching or down else tuning.eye_height


func body_height() -> float:
	return tuning.crouch_height if crouching or down else tuning.height


func can_act() -> bool:
	return not down


## Knocks him over, from any machine that decides it (the host): push is a speed he gets, in the world.
func knock_down(seconds: float, push := Vector3.ZERO) -> void:
	Net.tell(authority, self, &"fall", [seconds, push])


# --- His own machine ----------------------------------------------------------------------------------------------------------

## seconds: how long he lies there.
func fall(seconds: float, push := Vector3.ZERO) -> void:
	if local == null:
		return
	if seat != null:
		Net.ask_host(Truck.here(self).seats, &"ask_get_out")
		return
	velocity += frame().basis.inverse() * push
	local.movement.fall(seconds)


## Uses the thing he looks at. The host checks that he can.
func ask_use(what: Interactable) -> void:
	if Net.asking != authority or what == null or not can_act():
		return
	if Component.distance(eyes(), what) <= what.reach + tuning.reach_slack:
		what.use(self)


# --- On every machine (TruckSeats) ---------------------------------------------------------------------------------------------------

func sit_down(where: Truck, on: Seat) -> void:
	seat = on
	crouching = false
	_shape.disabled = true
	controls.clear()
	if is_mine:
		put_on(where, _on_seat())
		yaw = PI                                # (the truck's front is +Z, his is -Z)
		pitch = 0.0
		local.movement.forget()


func stand_up() -> void:
	var from := seat
	seat = null
	_shape.disabled = false
	controls.clear()
	if is_mine and ride != null:
		local.movement.climb_out(from)


func _on_seat() -> Transform3D:
	return Transform3D(Basis.IDENTITY, seat.position)


func set_crouching(on: bool) -> void:
	crouching = on
	_capsule.radius = tuning.radius
	_capsule.height = tuning.crouch_height if on else tuning.height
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


## Host: whoever walks into something loose moves it.
func _push() -> void:
	var way := Vector3(velocity.x, 0.0, velocity.z).normalized()
	var hit := KinematicCollision3D.new()
	if mover.test_move(mover.global_transform, way * 0.25, hit):
		var thing := LooseThing.of(hit.get_collider() as Node)
		if thing != null:
			thing.push(way, hit.get_position())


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
	var turn := Quaternion.from_euler(Vector3(pitch, yaw, 0.0))
	return [ride.number if ride != null else 0, _now.origin, velocity, turn, flags, controls.steer if seat != null else 0.0]


func net_apply(state: Array) -> void:
	puppet.news = state
