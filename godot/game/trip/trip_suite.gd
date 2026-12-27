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


## The kinds of what he holds.
func held(player := me) -> Array[StringName]:
	var out: Array[StringName] = []
	for hold: HandsHold in Hands.of(player).holds:
		if hold.thing != null:
			out.append(hold.thing.kind)
	return out


## Out of his hands and out of the world.
func empty_hands() -> void:
	for hold: HandsHold in Hands.of(me).holds:
		if hold.thing != null:
			place.things.take_away(hold.thing)


## In his hand, from nowhere.
func give(kind: StringName) -> Thing:
	var made := place.things.put_out(kind, Transform3D(Basis.IDENTITY, me.eyes() + me.facing() * 0.4))
	Hands.of(me).perform(&"pick_up", made)
	return made


## Puts him a step before it, and has him use it.
func use(what: Interactable, other := false) -> void:
	var at := place.uses._offers[what].global_position
	var from := me.global_position - at
	from.y = 0.0
	if from.length() > 1.4 or from.length() < 0.5:
		from = Vector3.BACK * 1.0 if from.is_zero_approx() else from.normalized()
		me.put_at(Transform3D(Basis.IDENTITY, Vector3(at.x, at.y - 1.0, at.z) + from))
	ask(what, other)
	await steps(2)


## What pressing the button does, without having to stand and look just right.
func ask(what: Interactable, other := false) -> void:
	Net.ask_host(me, &"ask_use", [what, other])


func goods(stop: int, item: StringName) -> Interactable:
	for each: Interactable in place.shops._goods:
		var spot := place.shops._goods[each]
		if spot.item == item and place.stops[stop].is_ancestor_of(spot) and spot.visible:
			return each
	return null


func rig_to(stop: int) -> void:
	place.put_rig(run.route.stops[stop].metres)
	place.truck.handbrake_on = true
	await seconds(0.5)
