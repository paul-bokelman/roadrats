class_name TigerSuite
extends TestSuite
## What the tests of the tiger share: the yard, standing still, with this machine's own player far enough away.

var yard: TigerYard
var tiger: Tiger
var cage: TigerCage
var run: Run
var trailer: Trailer
var truck: Truck
var me: Player
var wants := PlayerIntent.new()


func _ready() -> void:
	yard = TigerYard.make(_kind())
	add_child(yard)
	tiger = yard.tiger
	cage = yard.cage
	run = yard.run
	trailer = yard.track.trailer
	truck = yard.track.truck
	me = yard.me
	me.local.input.script_intent = wants
	yard.track.ride(me, 0.0, -1.5, 0.0, truck)
	yard.make_hungry(0.1)


func _kind() -> String:
	return "flat"


## Out, and past its first roar.
func let_out() -> void:
	yard.make_hungry(0.75)
	yard.let_out()
	await until(func() -> bool: return not tiger.inside, 6.0)


## Whether all four paws and its middle are over something of the rig.
func is_aboard() -> bool:
	return tiger.inside or (tiger.ride != null and tiger.ride.deck.holds(tiger.in_frame().origin, 0.0))
