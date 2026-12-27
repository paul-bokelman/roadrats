class_name TripUses
extends Node
## Things of the run that are used by looking at them and pressing use: goods, the water barrels. Whoever has such a thing
## offers it here with what happens then, on the host; whether he took it without paying is `by.steals`.
## Small things in a cooler or on a shelf are hard to hit with a look, so near is good enough here.

const AROUND := 0.3                  ## metres beside where he looks: shelves and glass are in the way of small things
const BEHIND := 0.7                  ## and behind what is in the way

var looked_at: Interactable = null   ## what this machine's player looks at of all that is offered, as of this step

var _place: TripPlace
var _offers: Dictionary[Interactable, Node3D] = {}


func setup(place: TripPlace) -> void:
	_place = place
	process_physics_priority = Traveller.PRIORITY + 1      # (after the player has read his buttons and looked)


## On every machine, with the same names. under: what the look hits, or what holds it. thing: where it is.
func offer(under: Node, thing: Node3D, does: Callable) -> Interactable:
	var use := Interactable.new()
	use.name = "Use"
	use.seen_at = thing
	use.used.connect(func(by: Node) -> void:
		if may(by as Player):
			does.call(by))
	under.add_child(use)
	_offers[use] = thing
	use.tree_exiting.connect(func() -> void: _offers.erase(use))
	return use


## Whether the rules let him do things.
func may(player: Player) -> bool:
	var person := _place.person(player)
	return person != null and person.is_alive() and player.can_act() and not _place.run.is_over()


func _physics_process(_delta: float) -> void:
	var me := _place.players.me()
	if me == null or me.local == null or me.seat != null or not may(me):
		looked_at = null
		return
	var straight := me.local.reach.usable()
	looked_at = straight if _offers.has(straight) else null
	if straight == null:
		looked_at = _near(me)
		if looked_at != null and me.local.intent.use:       # (what he looks straight at he uses by himself)
			Net.ask_host(me, &"ask_use", [looked_at, me.local.intent.steal])


func _near(me: Player) -> Interactable:
	var reach := me.local.reach
	if not is_instance_valid(reach.hit):
		return null
	var end := reach.point + me.eyes().direction_to(reach.point) * BEHIND
	var best: Interactable = null
	var near := AROUND
	for each: Interactable in _offers:
		var at := _offers[each].global_position
		var away := at.distance_to(Geometry3D.get_closest_point_to_segment(at, reach.point, end))
		if away < near and _offers[each].is_visible_in_tree() and me.eyes().distance_to(at) < each.reach:
			near = away
			best = each
	return best
