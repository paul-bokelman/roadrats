class_name ThingsSuite
extends TestSuite
## What the tests of things and hands share: the lab with nothing laid out, me by script, and a friend on this machine.

var lab: ThingsLab
var truck: Truck
var me: Player
var hands: Hands
var wants := PlayerIntent.new()

const YARD := Vector3(4.0, 0.03, 20.0)


func _ready() -> void:
	lab = (load("res://things/lab.tscn") as PackedScene).instantiate() as ThingsLab
	lab.lays_out = false
	add_child(lab)
	truck = lab.track.truck
	me = lab.track.players.me()
	me.local.input.script_intent = wants
	hands = Hands.of(me)
	hands.acts.buttons.scripted = true
	stand(me, YARD)


## Looking down -Z.
func stand(player: Player, at: Vector3, yaw := 0.0, pitch := -0.5) -> void:
	player.put_at(Transform3D(Basis.IDENTITY, at))
	player.yaw = yaw
	player.pitch = pitch


func friend(at: Vector3, yaw := 0.0) -> Player:
	var made := Player.create(1)            # (played here, too: nothing is told over a line)
	made.name = "Friend"
	made.position = at
	add_child(made)
	ThingsLab.dress(made)
	Hands.give(made).acts.buttons.scripted = true
	made.local.input.script_intent = PlayerIntent.new()
	stand(made, at, yaw)
	return made


func put(kind: StringName, at: Vector3, velocity := Vector3.ZERO, on: Ride = null) -> Thing:
	return lab.things.put_out(kind, Transform3D(Basis.IDENTITY, at), velocity, on)


## On his hands at once, without looking for it.
func hold(player: Player, kind: StringName) -> Thing:
	var thing := put(kind, player.place().origin + Vector3.UP)
	var its := Hands.of(player)
	Net.tell_all(its, &"took", [thing, its.hand_for(thing)])
	return thing


## A mark of the truck's model, seen from the truck. (Its look is drawn a moment behind: so not from the truck itself.)
func spot(mark: String) -> Transform3D:
	var model := truck.look as Node3D
	return (model.global_transform.affine_inverse() * (model.find_child(mark, true, false) as Node3D).global_transform).orthonormalized()


func look_at_it(player: Player, at: Vector3) -> void:
	var way := (player.frame().basis.inverse() * (at - player.eyes())).normalized()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = asin(way.y)


func press(button: String, time := 0.05, player := me) -> void:
	var buttons := Hands.of(player).acts.buttons
	buttons.punch_held = button == "punch"
	buttons.throw_held = button == "throw"
	await seconds(time)
	buttons.punch_held = false
	buttons.throw_held = false
	await steps(3)


func use() -> void:
	wants.use = true
	await seconds(0.1)
