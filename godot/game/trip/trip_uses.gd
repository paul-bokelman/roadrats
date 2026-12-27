class_name TripUses
extends Node
## Looking at something of the run and pressing use: goods, the hood, the cargo. Whoever has such a thing offers it here with
## what happens then. The host checks who asks, that he can, and that he is near.
## (A bridge: Player.ask_use can't say "with a hand out", which is how things are stolen and undone, and it measures to the
## shapes of what rides, which are far above the world.)

class Offer:
	var thing: Node3D                ## where it is
	var does: Callable               ## (by: Player, other: bool) on the host

	func _init(the_thing: Node3D, what_happens: Callable) -> void:
		thing = the_thing
		does = what_happens


const AROUND := 0.3                  ## metres beside where he looks: shelves and glass are in the way of small things
const BEHIND := 0.7                  ## and behind what is in the way

var looked_at: Interactable = null   ## what this machine's player looks at of all that is offered, as of this step

var _place: TripPlace
var _offers: Dictionary[Interactable, Offer] = {}


func setup(place: TripPlace) -> void:
	_place = place
	process_physics_priority = Traveller.PRIORITY + 1      # (after the player has read his buttons and looked)


## On every machine, with the same names. under: what the ray hits, or what holds it. thing: where it is.
func offer(under: Node, thing: Node3D, does: Callable) -> Interactable:
	var use := Interactable.new()
	use.name = "Use"
	under.add_child(use)
	_offers[use] = Offer.new(thing, does)
	use.tree_exiting.connect(func() -> void: _offers.erase(use))
	return use


func _find(me: Player) -> Interactable:
	if me.seat != null or not may(me):
		return null
	var reach := me.local.reach
	var use := reach.usable()
	if use == null and is_instance_valid(reach.hit) and me.eyes().distance_to(reach.point) < me.tuning.look_distance:
		var near := AROUND
		var end := reach.point + me.eyes().direction_to(reach.point) * BEHIND
		for each: Interactable in _offers:
			var at := _offers[each].thing.global_position
			var away := at.distance_to(Geometry3D.get_closest_point_to_segment(at, reach.point, end))
			if away < near and _offers[each].thing.is_visible_in_tree():
				near = away
				use = each
	return use if _offers.has(use) and not use.prompt.is_empty() else null


## Whether the rules let him do things.
func may(player: Player) -> bool:
	var person := _place.person(player)
	return person != null and person.is_alive() and player.can_act() and not _place.run.is_over()


func _physics_process(_delta: float) -> void:
	var me := _place.players.me()
	looked_at = _find(me) if me != null and me.local != null else null
	if looked_at != null and me.local.intent.use:
		Net.ask_host(self, &"ask_do", [looked_at, me.local.intent.reach_held])


## other: with a hand out: steal it, undo it.
func ask_do(use: Interactable, other: bool) -> void:
	var by: Player = _place.players.of_id.get(Net.asking)
	if use == null or by == null or by.seat != null or not may(by) or not _offers.has(use):
		return
	var offer_ := _offers[use]
	var near := use.reach + by.tuning.reach_slack + _place.tuning.hand_reach
	if by.eyes().distance_to(offer_.thing.global_position) <= near:
		offer_.does.call(by, other)
