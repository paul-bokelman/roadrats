class_name TripSuite
extends TestSuite
## What the tests of a joined-up run share: the whole place of one seed, and this machine's own player by script.

var place: TripPlace
var run: Run
var me: Player
var wants := PlayerIntent.new()      ## what he does


func _ready() -> void:
	App.begin()
	App.game.next_seed = 1
	App.play_solo()
	place = App.game.here as TripPlace
	run = place.run
	me = place.players.me()
	me.local.input.script_intent = wants


## Puts him a step before it, looking at it, and has him use it.
func use(what: Interactable, other := false) -> void:
	var at := place.uses._offers[what].thing.global_position
	var from := me.global_position - at
	from.y = 0.0
	if from.length() > 1.4 or from.length() < 0.5:
		from = Vector3.BACK * 1.0 if from.is_zero_approx() else from.normalized()
		me.put_at(Transform3D(Basis.IDENTITY, Vector3(at.x, at.y - 1.0, at.z) + from))
	ask(what, other)
	await steps(2)


## What pressing the button does, without having to stand and look just right.
func ask(what: Interactable, other := false) -> void:
	Net.ask_host(place.uses, &"ask_do", [what, other])


func goods(stop: int, item: StringName) -> Interactable:
	for each: Interactable in place.shops._goods:
		var spot := place.shops._goods[each]
		if spot.item == item and place.stops[stop].is_ancestor_of(spot) and spot.visible:
			return each
	return null


func rig_to(stop: int) -> void:
	place.engine.forget()
	place.put_rig(run.route.stops[stop].metres)
	place.engine.forget()
	place.truck.handbrake_on = true
	await seconds(0.5)
