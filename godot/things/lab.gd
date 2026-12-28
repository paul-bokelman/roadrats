class_name ThingsLab
extends Node3D
## Every kind of thing lies in the yard, and the truck stands there: tools for trying hands and things.
##   godot --path godot res://things/lab.tscn     `-- --drive`: the truck drives off. `--truck=box`, `--alone`: see TestTrack.
##   `-- --ditch`: the truck stands before a ditch, two planks beside it.
##   `-- --sand`: the rig stands axle-deep in soft sand, two planks beside it.
## The tests, the films and tools/net_smoke.sh things use it, too.

const LOOK := preload("res://cast/player_figure.tscn")
const DITCH := preload("res://things/ditch.tscn")
const DITCH_AT := Vector3(-16.0, 0.0, 60.0)       ## the middle of its gap, beside the road
const SAND := 273.0                  ## metres along the track's rough strip (TrackRough), where its sand is deepest
const ROWS := 3
const APART := 1.3                    ## metres

@export var lays_out := true         ## everything, in rows

var laid: Dictionary[StringName, Thing] = {}

@onready var track: TestTrack = $Track
@onready var things: Things = $Things


func _ready() -> void:
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-30, 0.1, -30)))
	track.place(35.0)
	track.truck.handbrake_on = true
	for player: Player in track.players.of_id.values():
		dress(player)
	track.players.child_entered_tree.connect(func(child: Node) -> void:
		if child is Player:
			child.ready.connect(func() -> void: dress(child as Player), CONNECT_ONE_SHOT))
	Hands.give_all(track.players)
	if lays_out and Net.is_host():
		lay_out.call_deferred()
	if "--ditch" in OS.get_cmdline_user_args() and Net.is_host():
		var gap := dig_ditch()
		for side: float in [-2.6, 2.6]:
			things.put_out.call_deferred(&"plank", Transform3D(Basis(Vector3.UP, PI * 0.5), gap + Vector3(side, 0.1, -4.0)))
		for player: Player in track.players.of_id.values():
			player.put_at(Transform3D(Basis.IDENTITY, gap + Vector3(0.0, 0.05, -3.0)))
	if "--sand" in OS.get_cmdline_user_args() and Net.is_host():
		var front := into_sand(SAND, 0.0)
		for side: float in [-2.2, 2.2]:
			things.put_out.call_deferred(&"plank", Transform3D(Basis(Vector3.UP, PI * 0.5), front + Vector3(side, 0.2, 3.0)))
		for player: Player in track.players.of_id.values():
			player.put_at(Transform3D(Basis.IDENTITY, front + Vector3(0.0, 0.1, 4.0)))


## In the yard beside the road.
func lay_out() -> void:
	var i := 0
	for kind: StringName in Content.ids(&"thing"):
		laid[kind] = things.put_out(kind, Transform3D(Basis.IDENTITY, Vector3(2.4 + (i % ROWS) * APART, 0.15, 12.0 - floorf(i / float(ROWS)) * APART)))
		i += 1


## Two banks 0.8 m high with 2 m between them, for planks: the truck (and its trailer) stands on the near one, facing the
## gap, its front wheels `before` it. Returns the middle of the gap, at the height of the banks.
func dig_ditch(before := 3.0) -> Vector3:
	if not has_node(^"Ditch"):
		var ditch := DITCH.instantiate() as Node3D
		ditch.position = DITCH_AT
		add_child(ditch)
	var top := DITCH_AT + Vector3.UP * 0.8
	var front: float = track.truck.wheel_middles[0].z
	track.truck.put_at(Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.02, -1.0 - before - front)))
	track.truck.set_off(Vector3.ZERO)
	if track.trailer != null:
		track.trailer.put_behind(track.truck)
		track.trailer.set_off(Vector3.ZERO)
	return top


## The rig on the soft sand at the end of the track's rough strip (the lab has no desert: TrackRough says how soft it is,
## through RideWheels.softness), so far along it, at this speed: from 258 m at a crawl it drives in and sticks. Returns where
## the ground is between its front wheels.
func into_sand(along := SAND, speed := 0.0) -> Vector3:
	track.place_rough(along, speed)
	track.truck.handbrake_on = false
	var front: Vector3 = track.truck.wheel_middles[0]
	return track.rough.spot(along + front.z).origin


## The guy, instead of the plain shape a player still has (Player.LOOK).
static func dress(player: Player) -> void:
	if player.look is PlayerFigure:
		return
	player.look.free()
	player.look = LOOK.instantiate() as PlayerLook
	player.look.top_level = true
	player.add_child(player.look)
	player.look.setup(player)
	if player.local != null:
		player.look.hide_from_owner()
