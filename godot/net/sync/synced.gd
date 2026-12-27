class_name Synced
extends Node
## Building block: its parent looks the same on every machine. Add it as a child of something that moves; the parent has
##   func net_state() -> Array              what others need to see it: positions, rotations, flags, numbers
##   func net_apply(state: Array) -> void   shows such a state (called only on the other machines, smoothly blended)
##
## One machine owns it and sends: the host, unless make(player_id) says otherwise (a player owns their own
## character; say the same on every machine). Ask is_mine() before moving it: on the others, a
## physics body should be frozen. Only changes are sent, and a sleeping body costs nothing.
## Positions, floats and Quaternions glide between packets; everything else jumps. Send rotations as Quaternion
## (angles would glide the wrong way round). Keep states short: about 47 props of a position and a rotation fit a packet.
## The path of this node must be the same on every machine: name whatever is created while playing.

var number := 0                       ## how packets call it: the same on every machine
var sent := PackedByteArray()         ## what the others know
var rested := false                   ## they also surely have the last state (it was sent reliably)
var past := StateBuffer.new()         ## on the other machines: what arrived

var _body: RigidBody3D


static func make(owned_by := Net.HOST) -> Synced:
	var made := Synced.new()
	made.name = "Synced"
	made.set_multiplayer_authority(owned_by)
	return made


func is_mine() -> bool:
	return is_multiplayer_authority()


func _enter_tree() -> void:
	_body = get_parent() as RigidBody3D
	past.snap_distance = Net.TUNING.snap_distance
	past.longest_gap = 2.0 / Net.TUNING.sends_per_second
	Net.sync.add(self)


func _exit_tree() -> void:
	Net.sync.remove(self)


## A physics body asleep since its last send needs no look at all.
func is_idle() -> bool:
	return rested and _body != null and _body.sleeping


func read() -> Array:
	return get_parent().call(&"net_state")


func show_state(state: Array) -> void:
	get_parent().call(&"net_apply", state)
