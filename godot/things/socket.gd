class_name Socket
extends Node3D
## A place that something fits into: the cage's hatch, the truck's filler, a bracket for the spare tyre. Put one on whatever
## it belongs to, with the ids of what it takes, and listen (on the host).
##   takes: he looks at it with that in his hands and presses use, or throws it there: `filled`. Then the thing is gone,
##          or, with `keeps`, sits there until somebody takes it out.
##   drinks: what may be poured into it ("gas"): `poured`, for as long as he pours.

signal filled(thing: Thing, by: Player)       ## host
signal poured(litres: float, by: Player)      ## host

static var all: Array[Socket] = []

@export var takes: Array[StringName] = []
@export var drinks := &""
@export var keeps := false
@export var prompt := "Put it in"
@export var reach := 2.0                      ## metres from his eyes
@export var wide := 0.35                      ## what is thrown within so many metres of it goes in
@export var enabled := true

var kept: Thing = null


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


## What it is on, or null.
func ride() -> Ride:
	var node := get_parent()
	while node != null and node is not Ride:
		node = node.get_parent()
	return node as Ride


func fits(thing: Thing) -> bool:
	return enabled and kept == null and thing.kind in takes


func lets_pour(thing: Thing) -> bool:
	return enabled and drinks != &"" and thing.contents != null and thing.def.holds == drinks and not thing.contents.is_empty()


## Host.
func fill(thing: Thing, by: Player) -> void:
	filled.emit(thing, by)
	if keeps:
		Net.tell_all(self, &"keep", [thing])
	else:
		Things.here(self).take_away(thing)


## Everybody.
func keep(thing: Thing) -> void:
	for player: Player in Player.everyone:
		if Hands.of(player) != null:
			Hands.of(player).forget(thing)
	kept = thing
	thing.rest_in(self)


## Host: something flies past. The first that takes it has it.
static func catch(thing: Thing) -> void:
	for socket: Socket in all:
		if socket.fits(thing) and thing.kept_by == null and thing.is_free() and thing.middle().distance_to(socket.global_position) < socket.wide:
			socket.fill(thing, thing.thrown_by)
			return


## The one he looks at that has a use for this, or null.
static func before(eyes: Vector3, way: Vector3, thing: Thing) -> Socket:
	var best: Socket = null
	var nearest := 0.55                       # (metres beside where he looks)
	for socket: Socket in all:
		if not socket.fits(thing) and not socket.lets_pour(thing):
			continue
		var to := socket.global_position - eyes
		var along := to.dot(way)
		if along < 0.0 or to.length() > socket.reach:
			continue
		var off := (to - way * along).length()
		if off < nearest:
			nearest = off
			best = socket
	return best
