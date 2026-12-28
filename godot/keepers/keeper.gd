class_name Keeper
extends CharacterBody3D
## Whoever runs a stop. The host decides what he does (KeeperMind) and moves this body; every machine sees it (KeeperShow).

signal content                      ## the buyer, on every machine: he has looked at the cargo, and nods
signal mumbled(angry: bool)         ## he says something, on every machine: his mouth moves for KeeperTuning.talks_for

enum Doing { STANDS, WALKS, CHASES, SHAKES, LIES, PEERS, SHOUTS }
enum Sign { NODS, REFUSES, POINTS, SWINGS, WAVES }

const TUNING: KeeperTuning = preload("res://keepers/keeper_tuning.tres")

var kind := &""                     ## of his stop
var post: Transform3D               ## where he stands, looking to -Z
var doing := Doing.STANDS:
	set(value):
		var changes := value != doing
		doing = value
		if changes and is_node_ready():
			_fit_body()
var is_cross := false               ## the broom stays in his hand
var yaw := 0.0
var pitch := 0.0

var mind: KeeperMind = null         ## the host's
var show: KeeperShow

var _before := Vector3.ZERO
var _now := Vector3.ZERO
var _lifted := 0.0                  ## metres his body is higher than he is: he stands on his crate


static func create(for_kind: StringName, at: Transform3D) -> Keeper:
	var made := (load("res://keepers/keeper.tscn") as PackedScene).instantiate() as Keeper
	made.kind = for_kind
	made.post = at.orthonormalized()
	made.position = at.origin
	made.yaw = at.basis.get_euler().y
	return made


func _ready() -> void:
	_now = global_position
	_before = _now
	show = KeeperShow.new(self)
	add_child(show.figure)
	add_child(show.broom)
	if show.crate != null:
		add_child(show.crate)
	add_child(Synced.make())
	for part: CollisionShape3D in [$Shape, $Hit/Shape] as Array[CollisionShape3D]:
		part.shape = part.shape.duplicate()                # (each keeper his own: it grows on the crate)
	_fit_body()


## Host: he begins to live.
func wake(place: TripPlace, stop: int) -> void:
	mind = KeeperMind.new(self, place, stop)
	($Punchable as Punchable).punched.connect(func(by: Node, way: Vector3) -> void: mind.shoved(by as Player, way))
	($Hit as Area3D).body_entered.connect(mind.hit_by)


func _physics_process(delta: float) -> void:
	_before = _now
	if mind != null:
		mind.step(delta)
	_now = global_position


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(_now) < TUNING.wakes:
		show.step(_before.lerp(_now, Engine.get_physics_interpolation_fraction()), delta)


## At his post, on his crate, his body reaches as high as he is seen: a fist or a bottle at his face meets him.
func _fit_body() -> void:
	var up := 0.0
	if doing in [Doing.STANDS, Doing.SHOUTS] and global_position.distance_to(post.origin) < 0.5:
		up = TUNING.stands_up.get(kind, 0.0)
	if is_equal_approx(up, _lifted):
		return
	for part: CollisionShape3D in [$Shape, $Hit/Shape] as Array[CollisionShape3D]:
		var body := part.shape as CapsuleShape3D
		body.height += up - _lifted
		part.position.y += (up - _lifted) * 0.5
	_lifted = up


## Where his voice comes from.
func mouth() -> Vector3:
	return show.figure.eyes().origin


# --- The host tells everybody -----------------------------------------------------------------------------------------------

func signs(what: Sign, at := Vector3.ZERO) -> void:
	show.begin(what, at)
	if what == Sign.SWINGS:
		Audio.play(&"broom_swing", global_position + Vector3.UP)


func lands(at: Vector3) -> void:
	Audio.play(&"broom_hit", at)


func has_seen_it() -> void:
	content.emit()


func speaks(angry: bool) -> void:
	show.talk(TUNING.talks_for)
	mumbled.emit(angry)


# --- The network ------------------------------------------------------------------------------------------------------------

func net_state() -> Array:
	return [global_position, velocity, Quaternion(Vector3.UP, yaw), pitch, doing, is_cross]


func net_apply(state: Array) -> void:
	global_position = state[0]
	velocity = state[1]
	yaw = (state[2] as Quaternion).get_euler().y
	pitch = state[3]
	doing = state[4]
	is_cross = state[5]
