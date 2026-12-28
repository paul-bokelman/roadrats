class_name Lashing
extends Node
## The ropes over something heavy (any LooseThing) that stands on a Ride, down to the Ride's anchors on either side. Give a load
## one on every machine: Lashing.give(load, mount, ropes). While a rope holds, the load stays where it stood; jolts work each rope
## looser, the load shifts and knocks in the slack, and at the end the rope lets go and lies there as a `rope` thing. Anybody
## can tighten a loose one or undo it, and tie a `rope` thing over a load that stands on the deck. The host decides.

signal changed                                  ## every machine: a rope came or went: count()
signal worked(rope: int, looseness: float)      ## every machine: a jolt worked it looser, or somebody pulled it tight. 0 tight to 1
signal knocked(strength: float)                 ## every machine: the load came to the end of its slack. 0 to 1
signal let_go(rope: int, by: Node)              ## every machine: it is off. by: who undid it; null: it worked loose

var load: LooseThing
var mount: Ride


## Every machine. ropes: so many are tied from the start.
static func give(to: LooseThing, on: Ride, ropes := 0) -> Lashing:
	var made := Lashing.new()
	made.name = "Lashing"
	made.load = to
	made.mount = on
	made._starts_with = ropes
	to.add_child(made)
	return made


## The one on a load, or null.
static func of(what: Node) -> Lashing:
	return what.get_node_or_null(^"Lashing") as Lashing if what != null else null


var _starts_with := 0


## How many ropes hold it.
func count() -> int:
	return 0


func holds() -> bool:
	return count() > 0


## 0 tight to 1 about to let go; -1: no rope there.
func looseness(_rope: int) -> float:
	return -1.0


## Whether another rope could go over it now: it stands upright and still on the mount, and a pair of anchors is free.
func can_tie() -> bool:
	return false


## Host: another rope over it. False: it can't be done.
func tie(_by: Node = null) -> bool:
	return false


## Host: that rope off.
func undo(_rope: int, _by: Node = null) -> void:
	pass


## Host: something shook it (an event, a blow): every rope so much looser, of 1.
func jolt(_amount: float) -> void:
	pass
