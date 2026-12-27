extends SmokeTest
## Two copies in the start menu over a bad line: tools/net_smoke.sh menu. The client comes in and sits on the truck; he wants the
## host's colour and gets another; only the host can play; both stand up where they sat; the end shows both the same photo.

var place: TripPlace
var menu: StartMenu
var end: RunEnd

var _role := option("role")
var _parts: Array[String] = []


func _ready() -> void:
	Engine.max_fps = 75
	Net.my_name = _role
	Net.session_failed.connect(func(why: String) -> void: _parts.append("failed: " + why))
	App.begin()
	App.game.next_seed = 1
	if _role == "host":
		App.to_menu()
		check(await until(func() -> bool: return App.game.here != null, FIRST_WAIT), "alone in the menu")
		(App.game.here.get_node(^"Wardrobe") as Wardrobe).choose(&"red")
		Net.host(false, option("port").to_int())
	else:
		await pause(0.5)
		App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(_here, FIRST_WAIT), "hosting" if _role == "host" else "joined over the bad line")
	menu = place.get_node(^"Menu") as StartMenu
	check(menu != null, "in the menu")
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	return "%s" % [_parts]


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_online() and Net.is_place_ready() and place.is_node_ready() and place.players.me() != null


func _colour(id: int) -> StringName:
	return place.players.of_id[id].outfit.ids[WearDef.Place.COLOUR]


func _friend() -> int:
	for id: int in place.players.of_id:
		if id != Net.my_id():
			return id
	return 0


func _host() -> void:
	check(await until(func() -> bool: return "sits" in _parts, FIRST_WAIT), "the client sits there")
	check(menu.crew.figures.size() == 2, "two on the truck")
	_tell("same colour")
	check(await until(func() -> bool: return "dressed" in _parts), "he has dressed")
	check(_colour(_friend()) != _colour(Net.my_id()), "not in one colour: %s and %s" % [_colour(_friend()), _colour(Net.my_id())])
	check(menu.crew.figures[_friend()].outfit.ids[WearDef.Place.HAT] == &"cowboy_hat", "his hat shows here")
	_tell("try to play")
	check(await until(func() -> bool: return "tried" in _parts), "he pressed Play")
	await pause(0.5)
	check(menu.screen.is_waiting(), "and nothing began")
	menu.screen.play.emit()
	await pause(menu.tuning.swings + 1.5)
	check(await until(func() -> bool: return "stands" in _parts), "he is on his feet")
	var his := place.players.of_id[_friend()]
	var from_truck := place.truck.global_transform.affine_inverse() * his.global_position
	check(from_truck.distance_to(menu.tuning.stands[his.slot]) < 0.6, "beside the door, seen from here too: %s" % from_truck)
	place.link.set_physics_process(false)
	place.put_rig(place.run.route.buyer().metres - 6.0)
	await pause(1.0)
	_tell("end")
	check(await until(func() -> bool: return "photo" in _parts), "he has seen the photo")
	_tell("done")
	await pause(0.5)


func _client() -> void:
	check(menu.crew.figures.size() == 2, "two on the truck")
	check(not (menu.screen.get_node(^"%Play") as Control).visible, "no Play for me: I wait for the host")
	Net.ask_host(self, &"ask_say", ["sits"])
	check(await until(func() -> bool: return "same colour" in _parts), "my turn to dress")
	check(await until(func() -> bool: return _colour(Net.HOST) == &"red"), "the host is red")
	menu.wardrobe.choose(&"cowboy_hat")
	menu.wardrobe.choose(&"red")
	check(await until(func() -> bool: return place.players.me().outfit.ids[WearDef.Place.HAT] == &"cowboy_hat"), "the hat is on")
	await pause(1.0)
	check(_colour(Net.my_id()) != &"red", "red is taken: %s" % _colour(Net.my_id()))
	Net.ask_host(self, &"ask_say", ["dressed"])
	check(await until(func() -> bool: return "try to play" in _parts), "try it")
	menu.screen.play.emit()
	Net.ask_host(self, &"ask_say", ["tried"])
	check(await until(func() -> bool: return menu.screen == null), "the host's Play swings me into my eyes")
	var me := place.players.me()
	check(me.local.view.is_current() and not UiScreen.any_open(), "and I can move")
	Net.ask_host(self, &"ask_say", ["stands"])
	check(await until(func() -> bool: return end != null), "the end")
	check(end.photo.figures.size() == 2, "both are in the photo")
	await pause(1.5)
	var mark := place.stops[-1].parked(RigWay.nose_of(place.truck)).origin
	check(place.truck.global_position.distance_to(mark) < 0.6, "the truck stands on its mark here too: %.2f m off" % place.truck.global_position.distance_to(mark))
	Net.ask_host(self, &"ask_say", ["photo"])
	check(await until(func() -> bool: return "done" in _parts), "done")


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func begin(part: String) -> void:
	_parts.append(part)
	if part == "end":
		end = RunEnd.new()
		place.add_child(end)
		end.begin(place, RunEnding.delivered(place.run, RunTuning.standard()))


func ask_say(part: String) -> void:
	_parts.append(part)
