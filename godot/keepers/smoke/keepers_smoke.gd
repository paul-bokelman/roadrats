extends SmokeTest
## Two copies of the game at the stall and at the buyer's over a bad line: tools/net_smoke.sh keepers. The host angers the
## keeper before the client comes, who has to find him angry; then the client robs him (seen at once, or once he turns round
## and sees it in his hands), and is chased and floored; a rock
## floors the keeper; the truck leaves; the cargo is delivered.

const OUTSIDE := Vector3(-24.0, 0.3, 4.0)      ## of the stall's lot
const APART := 0.35                            ## metres he may be elsewhere on the other machine while he stands

var place: TripPlace
var me: Player
var keeper: Keeper

var _role := option("role")
var _parts: Array[String] = []
var _seen := {}                      ## host: part: where the client saw him, doing what
var _joined := false
var _stall := 0
var _said := 0


func _ready() -> void:
	Engine.max_fps = 75
	Net.my_name = _role
	Net.session_failed.connect(func(why: String) -> void: _parts.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _joined = true)
	App.begin()
	App.game.next_seed = 1
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready()


func _begin() -> void:
	me = place.players.me()
	me.local.input.script_intent = PlayerIntent.new()
	var keepers := place.get_node(^"Keepers") as Keepers
	keepers.mumbled.connect(func(_who: Keeper, _angry: bool) -> void: _said += 1)
	for stop in place.stops.size():
		if place.run.route.stops[stop].kind == &"stall":
			_stall = stop
	keeper = keepers.of_stop[_stall]


func _stand(at: Vector3) -> void:
	var there := place.stops[_stall].global_transform * at
	place.desert.prepare_solid(there)
	me.put_at(Transform3D(Basis.IDENTITY, there))


# --- The host -----------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	_begin()
	place.put_rig(place.run.route.stops[_stall].metres)
	place.truck.handbrake_on = true
	_stand(Vector3(0.0, 0.2, 3.0))
	await pause(1.0)
	(place.get_node(^"Keepers") as Keepers).anger(_stall, me)          # (as if he had seen me take something)
	_stand(OUTSIDE)
	check(await until(func() -> bool: return _shakes() and _from_middle() > 16.0), "he shakes his broom at the edge")
	check(await until(func() -> bool:
		keeper.mind.anger = 20.0
		return _joined, FIRST_WAIT), "the client is here")
	check(await until(func() -> bool:
		keeper.mind.anger = 20.0
		return _seen.has("late")), "he looked")
	_compare("late")
	check((_seen["late"] as Array)[2], "with his broom, for who came late")
	keeper.mind.anger = 0.0
	check(await until(func() -> bool: return _is_home(), 40.0), "he goes home")
	await pause(1.0)
	_tell("home")
	check(await until(func() -> bool: return _seen.has("home")), "seen there")
	_compare("home")
	check(await until(func() -> bool: return keeper.is_cross), "the client robs him")
	check(keeper.mind.target != me, "and it is the client he is after")
	check(await until(func() -> bool: return _friend().down), "who is floored")
	check(place.run.person("1").is_alive(), "no more than that")
	var back := Basis(Vector3.UP, keeper.yaw) * Vector3.BACK
	place.things.put_out(&"rock", Transform3D(Basis.IDENTITY, keeper.global_position + Vector3.UP * 1.2 + back * 0.8), -back * 13.0)
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES, 3.0), "a rock floors him")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.CHASES), "he is up again")
	var last := place.stops.size() - 1
	place.put_rig(place.run.route.stops[_stall].metres + 150.0)
	place.truck.handbrake_on = true
	check(await until(func() -> bool: return not keeper.is_cross, 5.0), "the truck has left: he gives up")
	place.run.last_stop = last - 1
	place.desert.prepare_solid(place.stops[last].global_position)
	place.truck.put_at(place.stops[last].parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = true
	_tell("buyer")
	var there := place.stops[last].global_transform * Vector3(4.6, 0.2, -5.0)
	place.desert.prepare_solid(there)
	me.put_at(Transform3D(Basis.IDENTITY, there))
	check(await until(func() -> bool: return place.run.stage == Run.Stage.DELIVERED), "delivered")
	check(await until(func() -> bool: return _seen.has("peers"), 30.0), "both saw the buyer look at the cargo")
	_tell("over")
	await pause(1.0)


func _offer() -> Interactable:
	for each: Interactable in place.shops._goods:
		var spot := place.shops._goods[each]
		if TripShops.KINDS.has(spot.item) and place.stops[_stall].is_ancestor_of(spot) and spot.visible:
			return each
	return null


func _shakes() -> bool:
	return keeper.doing == Keeper.Doing.SHAKES


func _is_home() -> bool:
	return keeper.doing == Keeper.Doing.STANDS and keeper.global_position.distance_to(keeper.post.origin) < 0.4


func _from_middle() -> float:
	return absf((place.stops[_stall].global_transform.affine_inverse() * keeper.global_position).x)


func _friend() -> Player:
	for id: int in place.players.of_id:
		if id != Net.my_id():
			return place.players.of_id[id]
	return null


func _compare(part: String) -> void:
	var off := keeper.global_position.distance_to((_seen[part] as Array)[0] as Vector3)
	print("[measured] %s: the keeper is %.1f cm apart" % [part, off * 100.0])
	check(off < APART, "%s: in the same place" % part)


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func begin(part: String) -> void:
	_parts.append(part)


func ask_note(part: String, saw: Array) -> void:
	_seen[part] = saw


# --- The client ----------------------------------------------------------------------------------------------------------

func _note(part: String) -> void:
	Net.ask_host(self, &"ask_note", [part, [keeper.global_position, keeper.doing, keeper.is_cross]])


func _client() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here() and place.run.crew.size() == 2, FIRST_WAIT), "joined over the bad line")
	_begin()
	check(keeper.is_cross, "he is angry at once, for who came late")
	check(await until(func() -> bool: return _from_middle() > 15.0, 6.0), "and out at the edge (he paces there): %.1f m from the middle" % _from_middle())
	_stand(Vector3(-26.0, 0.3, 4.0))
	await pause(1.0)
	check(keeper.show.broom.visible or get_viewport().get_camera_3d().global_position.distance_to(keeper.global_position) > Keeper.TUNING.wakes, "the broom is seen")
	_note("late")
	check(await until(func() -> bool: return "home" in _parts, 60.0), "he went home")
	check(not keeper.is_cross and keeper.global_position.distance_to(keeper.post.origin) < 0.4, "here, too: cross %s, doing %d, %.2f m from his post" % [keeper.is_cross, keeper.doing, keeper.global_position.distance_to(keeper.post.origin)])
	_note("home")
	var offer := _offer()
	me.put_at(Transform3D(Basis.IDENTITY, place.uses._offers[offer].global_position + Vector3(0.0, -0.6, 0.0) + place.stops[_stall].global_basis.z))
	await pause(0.7)
	var said := _said
	Net.ask_host(me, &"ask_use", [offer, true])
	check(await until(func() -> bool: return keeper.is_cross), "robbed: he has his broom")
	check(await until(func() -> bool: return me.down), "and I am floored")
	check(_said > said, "he said something")
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.LIES and keeper.show.figure.is_limp()), "the rock: he lies there")
	check(await until(func() -> bool: return keeper.doing != Keeper.Doing.LIES and not keeper.show.figure.is_limp()), "and is up")
	check(await until(func() -> bool: return "buyer" in _parts, 30.0), "off to the buyer")
	keeper = (place.get_node(^"Keepers") as Keepers).of_stop[place.stops.size() - 1]
	var there := place.stops[-1].global_transform * Vector3(5.4, 0.2, -4.0)
	place.desert.prepare_solid(there)
	me.put_at(Transform3D(Basis.IDENTITY, there))
	check(await until(func() -> bool: return keeper.doing == Keeper.Doing.PEERS, 30.0), "he looks at the cargo")
	check(keeper.global_position.distance_to(place.cargo.global_position) < 3.0, "from close by")
	_note("peers")
	check(await until(func() -> bool: return "over" in _parts), "over")


func so_far() -> String:
	return "%s, %s; the keeper %s at %s, cross %s" % [_parts, _seen, Keeper.Doing.keys()[keeper.doing] if keeper != null else "", keeper.global_position if keeper != null else Vector3.INF, keeper != null and keeper.is_cross]
