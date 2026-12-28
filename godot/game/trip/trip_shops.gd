class_name TripShops
extends Node
## Buying and stealing at the stops: look at a thing, use it, and the crew's cash pays; with a hand out as well, nobody pays.
## What he gets is a Thing in his hand, and gone from the shelf for everybody; food is a sandwich to eat by hand. A jug stands
## at every water barrel and is filled there. Whoever was robbed sells nothing any more (Keepers says what else he does).
## What somebody drinks or swallows goes to the rules from here.

## What the goods are once somebody has them in his hand.
const KINDS: Dictionary[StringName, StringName] = {&"can": &"gas_can", &"beer": &"beer", &"pills": &"pills", &"food": &"sandwich"}
const JUG := &"water_jug"
const JUG_BESIDE := 0.75             ## metres from the barrel's middle, towards the road

var _place: TripPlace
var _goods: Dictionary[Interactable, GoodsSpot] = {}
var _shelves: Array[GoodsSpot] = []  ## all that can be taken away, the same order everywhere
var _taken: Array[int] = []          ## of those
var _barrels: Dictionary[int, Node3D] = {}        ## by stop
var _offers_water: Dictionary[int, Interactable] = {}


func setup(place: TripPlace) -> void:
	_place = place
	for number in place.stops.size():
		for goods: GoodsSpot in place.stops[number].goods():
			_lay_out(number, goods)
	place.run.keeper_angered.connect(_on_angered)
	place.run.stop_reached.connect(func(stop: int) -> void:
		if stop < place.run.route.stops.size() - 1:
			place.hud.title(place.run.route.stops[stop].title))
	if Net.is_host():
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"clear", [_taken]))
		place.run.stop_reached.connect(_put_jug)
		place.things.used_up.connect(_on_used_up)
		for number in place.stops.size():                # (a pump that blew up sells no gas: the rules hear of it here)
			place.stops[number].pump_blew.connect(func(_at: Vector3) -> void: place.run.pump_gone(number))


## What lies there, for the prompt. null: it isn't goods.
func goods_of(use: Interactable) -> GoodsSpot:
	return _goods.get(use)


func _lay_out(stop: int, goods: GoodsSpot) -> void:
	if goods.item != GoodsSpot.WATER and not _place.run.sells(stop, goods.item):       # (what nothing sells any more lies there no longer)
		_put_away(goods)
	elif goods.item == GoodsSpot.WATER:
		var barrel := _barrel(_place.stops[stop], goods)
		_barrels[stop] = barrel
		_offers_water[stop] = _offer(barrel, barrel, "Water", _draw_water)
	else:
		var model := goods.get_child(0) as Node3D
		_goods[_offer(model, goods, "Buy", _sell.bind(stop, goods))] = goods
		if goods.item not in Run.SERVICES:
			_shelves.append(goods)


func _put_away(goods: GoodsSpot) -> void:
	goods.visible = false
	goods.process_mode = Node.PROCESS_MODE_DISABLED


func _offer(under: Node, thing: Node3D, prompt: String, does: Callable) -> Interactable:
	var use := _place.uses.offer(under, thing, does)
	use.prompt = prompt
	return use


## The mark for water stands in a barrel that is a thing of the stop's.
func _barrel(stop: Stop, mark: GoodsSpot) -> Node3D:
	var best: Node3D = mark
	var near := INF
	for found: Node in stop.find_children("WaterBarrel*", "Node3D", true, false):
		var away := (found as Node3D).global_position.distance_to(mark.global_position)
		if away < near:
			near = away
			best = found as Node3D
	return best


# --- The host sells -----------------------------------------------------------------------------------------------------

## The ground there is solid now that the truck is near.
func _put_jug(stop: int) -> void:
	if _barrels.has(stop):
		var at := _barrels[stop].global_position + _place.stops[stop].global_basis.z * JUG_BESIDE
		at.y = maxf(_place.stops[stop].global_position.y, _place.desert.height(at.x, at.z)) + 0.08
		_place.things.put_out(JUG, Transform3D(Basis.IDENTITY, at))


## Into the jug if he has one; else he drinks, which sobers him up a little.
func _draw_water(by: Player) -> void:
	for hold: HandsHold in Hands.of(by).holds:
		if hold.thing != null and hold.thing.kind == JUG:
			hold.thing.contents.left = hold.thing.def.amount
			return
	_place.hud.tell(by, "That clears the head a little." if _place.run.drink_water(str(by.slot)) else "Cool and wet.")


func _sell(by: Player, stop: int, goods: GoodsSpot) -> void:
	var run := _place.run
	if run.is_angry(stop) and not by.steals:
		_place.hud.tell(by, "He won't sell you anything now.")
		(_place.get_node(^"Keepers") as Keepers).refused(stop, by)
		return
	if KINDS.has(goods.item) and not _has_room(by):
		return
	if not (run.steal(stop, goods.item) if by.steals else run.buy(stop, goods.item)):
		_place.hud.tell(by, _why_not(stop, goods, by.steals))
		return
	if goods.item in Run.SERVICES:
		return
	_taken.append(_shelves.find(goods))
	Net.tell_all(self, &"clear", [_taken])
	var at := goods.global_transform.orthonormalized()
	Hands.of(by).perform(&"pick_up", _place.things.put_out(KINDS[goods.item], at))


func _has_room(by: Player) -> bool:
	var hands := Hands.of(by)
	if hands.heavy.thing == null and hands.haul.friend == null and not hands.has_both_full():
		return true
	_place.hud.tell(by, "Your hands are full.")
	return false


func _on_used_up(thing: Thing, by: Player) -> void:
	match thing.kind:
		&"beer": _place.run.drink_beer(str(by.slot))
		&"pills": _place.run.swallow_pill(str(by.slot))
		_:
			match thing.def.holds:               # (his strength is his own: Hands gives it back)
				&"food": _place.run.eat(str(by.slot))
				&"water": _place.run.drink_water(str(by.slot))


func _why_not(stop: int, goods: GoodsSpot, steals: bool) -> String:
	var run := _place.run
	if goods.item in Run.SERVICES and run.stop_here() != stop:
		return "The truck isn't here."
	if steals and goods.item in Run.NOT_STOLEN:
		return "Nobody works for free."
	if not steals and goods.price() > run.cash:
		return "Not enough cash."
	if goods.item == &"gas" and not run.sells(stop, &"gas"):
		return "The pump is gone."
	return "The tank is full." if goods.item == &"gas" else "Not for sale."


# --- On every machine --------------------------------------------------------------------------------------------------

## These lie there no longer.
func clear(taken: Array) -> void:
	for i: int in taken:
		var model := _shelves[i].get_child(0) as Node3D
		model.visible = false
		_shelves[i].visible = false
		model.process_mode = Node.PROCESS_MODE_DISABLED        # (and nothing solid is left)


func _on_angered(stop: int) -> void:
	_place.hud.say("%s will remember that." % _place.run.route.stops[stop].title)
