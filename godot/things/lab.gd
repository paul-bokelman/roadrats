class_name ThingsLab
extends Node3D
## Every kind of thing lies in the yard, and the truck stands there: tools for trying hands and things.
##   godot --path godot res://things/lab.tscn     `-- --drive`: the truck drives off. `--truck=box`, `--alone`: see TestTrack.
## The tests, the films and tools/net_smoke.sh things use it, too.

const LOOK := preload("res://cast/player_figure.tscn")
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


## In the yard beside the road.
func lay_out() -> void:
	var i := 0
	for kind: StringName in Content.ids(&"thing"):
		laid[kind] = things.put_out(kind, Transform3D(Basis.IDENTITY, Vector3(2.4 + (i % ROWS) * APART, 0.15, 12.0 - floorf(i / float(ROWS)) * APART)))
		i += 1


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
