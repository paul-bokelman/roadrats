class_name TrackSuite
extends TestSuite
## What the tests of the truck and its riders share: the test track, its driver, and this machine's own player by script.

var track: TestTrack
var truck: Truck
var trailer: Trailer
var me: Player
var wants := PlayerIntent.new()     ## what he does


func _ready() -> void:
	track = (load("res://truck/track/test_track.tscn") as PackedScene).instantiate() as TestTrack
	track.truck_kind = _kind()
	track.tows = _tows()
	add_child(track)
	truck = track.truck
	trailer = track.trailer
	me = track.players.me()
	me.local.input.script_intent = wants


func _kind() -> String:
	return "flat"


func _tows() -> bool:
	return false


## A second player on this machine, moved by his own script.
func friend(at: Vector3, slot := 1) -> Player:
	var made := Player.create(slot, slot + 1)
	made.position = at
	add_child(made)
	made.local.input.script_intent = PlayerIntent.new()
	return made


func box_away() -> void:
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.1, -20)))


func kmh() -> float:
	return truck.forward_speed()


func on_deck() -> Vector3:
	return me.in_frame().origin
