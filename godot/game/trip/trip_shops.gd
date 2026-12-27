class_name TripShops
extends Node
## Buying and stealing at the stops: look at a thing, use it, and the crew's cash pays; with a hand out as well, nobody pays.
## What was taken is gone for everybody. The keepers are stand-ins who only stare at whoever robbed them.
## Beer, pills and plates of food lie there, but nobody hands them out yet.

const SELLS: Array[StringName] = [&"gas", &"repair", &"can", &"meat"]
const STARES_FROM := 40.0            ## metres: nearer than this a keeper moves

var _place: TripPlace
var _goods: Dictionary[Interactable, GoodsSpot] = {}
var _shelves: Array[GoodsSpot] = []  ## all that can be taken away, the same order everywhere
var _taken: Array[int] = []          ## of those
var _keepers: Dictionary[int, Figure] = {}        ## by stop
var _marks: Dictionary[int, Transform3D] = {}


func setup(place: TripPlace) -> void:
	_place = place
	for number in place.stops.size():
		for goods: GoodsSpot in place.stops[number].goods():
			_lay_out(number, goods)
		_put_keeper(number)
	place.run.keeper_angered.connect(_on_angered)
	place.run.stop_reached.connect(func(stop: int) -> void: place.hud.say(place.run.route.stops[stop].title))
	if Net.is_host():
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"clear", [_taken]))


## What lies there, for the prompt. null: it isn't goods.
func goods_of(use: Interactable) -> GoodsSpot:
	return _goods.get(use)


func _lay_out(stop: int, goods: GoodsSpot) -> void:
	if goods.item == GoodsSpot.WATER:
		var barrel := _barrel(_place.stops[stop], goods)
		_goods[_offer(barrel, barrel, "Take water", _draw_water)] = goods
	elif goods.item in SELLS:
		var model := goods.get_child(0) as Node3D
		_goods[_offer(model, goods, "Buy", _sell.bind(stop, goods))] = goods
		if goods.item not in Run.SERVICES:
			_shelves.append(goods)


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

func _draw_water(by: Player, _other: bool) -> void:
	if _has_room(by):
		_place.hands.give(by, TripHands.WATER)


func _sell(by: Player, steals: bool, stop: int, goods: GoodsSpot) -> void:
	var run := _place.run
	var carried := goods.item not in Run.SERVICES
	if carried and not _has_room(by):
		return
	if not (run.steal(stop, goods.item) if steals else run.buy(stop, goods.item)):
		_place.hud.tell(by, _why_not(stop, goods, steals))
	elif carried:
		_place.hands.give(by, goods.item)
		_taken.append(_shelves.find(goods))
		Net.tell_all(self, &"clear", [_taken])


func _has_room(by: Player) -> bool:
	if _place.hands.item(by) == &"":
		return true
	_place.hud.tell(by, "Your hands are full.")
	return false


func _why_not(stop: int, goods: GoodsSpot, steals: bool) -> String:
	var run := _place.run
	if goods.item in Run.SERVICES and run.stop_here() != stop:
		return "The truck isn't here."
	if steals and goods.item in Run.NOT_STOLEN:
		return "Nobody works for free."
	if not steals and goods.price() > run.cash:
		return "Not enough cash."
	return "The tank is full." if goods.item == &"gas" else "Nothing to mend."


# --- On every machine --------------------------------------------------------------------------------------------------

## These lie there no longer.
func clear(taken: Array) -> void:
	for i: int in taken:
		var model := _shelves[i].get_child(0) as Node3D
		model.visible = false
		_shelves[i].visible = false
		model.process_mode = Node.PROCESS_MODE_DISABLED        # (and nothing solid is left)


func _put_keeper(stop: int) -> void:
	var mark := _place.stops[stop].spot(StopSpot.KEEPER)
	if mark == null:
		return
	var keeper := Figure.create(Outfit.for_slot(NetSession.TUNING.max_players + stop))
	keeper.name = "Keeper"
	_place.stops[stop].add_child(keeper)
	_keepers[stop] = keeper
	_marks[stop] = mark.global_transform
	_pose(stop, 0.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for stop: int in _keepers:
		if camera.global_position.distance_to(_marks[stop].origin) < STARES_FROM:
			_pose(stop, delta)


func _pose(stop: int, delta: float) -> void:
	var at := _marks[stop]
	var looks := at.basis.get_euler().y
	var thief := _nearest(at.origin) if _place.run.is_angry(stop) else null
	if thief != null:
		var to := thief.global_position - at.origin
		looks = atan2(-to.x, -to.z)
	_keepers[stop].pose(at.origin, looks, Vector3.ZERO, delta)


func _nearest(to: Vector3) -> Player:
	var best: Player = null
	for player: Player in Player.everyone:
		if best == null or player.global_position.distance_squared_to(to) < best.global_position.distance_squared_to(to):
			best = player
	return best


func _on_angered(stop: int) -> void:
	_place.hud.say("%s will remember that." % _place.run.route.stops[stop].title)
