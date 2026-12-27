class_name PeopleSounds
extends SoundPart
## The crew and the keepers: steps by what is underfoot, landing, being knocked over, and what beer and pills are heard to do. And whether a
## friend talks near by: then the beds and the music make way.

const PILLS: Dictionary[StringName, StringName] = {         ## RunPerson.pill -> the sounds' family
	&"small": &"pill_small", &"float": &"pill_float", &"strange": &"pill_strange", &"legs": &"pill_legs", &"swapped": &"pill_swapped",
}
const KEEPERS: Dictionary[StringName, StringName] = {       ## the kind of stop -> its keeper's voice. Angry: <voice>_angry
	&"gas_station": &"keeper_gas", &"scrapyard": &"keeper_mechanic", &"diner": &"keeper_diner", &"stall": &"keeper_stall",
	&"buyer": &"keeper_buyer", &"pit_stop": &"keeper_gas",
}
const ONLY_HIS: Array[StringName] = [&"pill_strange", &"pill_swapped"]
const VOICE_NEAR := 15.0

var _run: Run
var _body_of := Callable()                 ## (who: String) -> Player
var _was: Dictionary[String, Array] = {}   ## state, beers, pill
var _seated: Array[int] = []
var _hover: Dictionary[int, SoundLoop] = {}


func setup(run: Run, body_of: Callable) -> void:
	_run = run
	_body_of = body_of
	for each: RunPerson in run.crew:
		_was[each.who] = [each.state, each.beers, each.pill]
	run.person_changed.connect(_on_person_changed)
	Audio.answer(&"footstep", _step)
	Audio.answer(&"land", _land)
	Audio.answer(&"land_hard", func(at: Variant, volume: float) -> void: _land(at, volume * 1.4))
	Net.voice.talking_changed.connect(func(_id: int, _on: bool) -> void: _mind_voices())


func _exit_tree() -> void:
	for id: StringName in [&"footstep", &"land", &"land_hard"] as Array[StringName]:
		Audio.answer(id, Callable())
	Audio.room.voice_near(false)


func look(_delta: float) -> void:
	_mind_voices()
	for player: Player in Player.everyone:
		if (player.seat != null) != (player.authority in _seated):
			_gets_in(player)
		_hovers(player)


func _gets_in(player: Player) -> void:
	if player.seat != null:
		_seated.append(player.authority)
	else:
		_seated.erase(player.authority)
	if _run.is_over():                     # (he is only being put in line for the photo)
		return
	Audio.play(&"truck_door_open", player.eyes())
	after(0.7, func() -> void:
		if is_instance_valid(player):
			Audio.play(&"truck_door_close", player.eyes()))


func _mind_voices() -> void:
	var near := false
	for player: Player in Player.everyone:
		near = near or not player.is_mine and Net.voice.is_talking(player.authority) and player.global_position.distance_to(ears()) < VOICE_NEAR
	Audio.room.voice_near(near)


# --- Feet --------------------------------------------------------------------------------------------------------------------

func _step(at: Variant, volume: float) -> void:
	var feet := at as Vector3
	if feet.distance_to(ears()) > Audio.TUNING.heard_to[&"step_ground"]:
		return
	var who := _at_feet(feet)
	var level := volume / T.step_as_given * (T.own_steps if who != null and who.is_mine else 1.0)
	if who != null and who.size < T.small:
		Audio.play(&"step_small", feet, level)
	elif who != null and who.ride != null:
		Audio.play(&"step_wood", feet, level)
	else:
		Audio.play(&"step_floor" if _is_indoors(feet) else &"step_ground", feet, level)


func _land(at: Variant, volume: float) -> void:
	var who := _at_feet(at as Vector3)
	Audio.play(&"land_wood" if who != null and who.ride != null else &"land", at, volume)


func _at_feet(at: Vector3) -> Player:
	for player: Player in Player.everyone:
		if player.global_position.distance_squared_to(at) < 0.8:
			return player
	return null


## Something solid is over him, so he is in a room.
func _is_indoors(feet: Vector3) -> bool:
	var up := PhysicsRayQueryParameters3D.create(feet + Vector3.UP, feet + Vector3.UP * 5.0, Layers.WORLD)
	return not get_viewport().world_3d.direct_space_state.intersect_ray(up).is_empty()


# --- What happens to them ------------------------------------------------------------------------------------------------------

func _on_person_changed(who: String) -> void:
	var person := _run.person(who)
	if person == null:
		return
	var was: Array = _was.get(who, [RunPerson.State.UP, 0, &""])
	_was[who] = [person.state, person.beers, person.pill]
	var body := _body_of.call(who) as Player
	if body == null:
		return
	var at := body.global_position
	if person.state != was[0] and person.state != RunPerson.State.UP and was[0] == RunPerson.State.UP:
		_falls(body)
	if person.beers > (was[1] as int):
		Audio.play(&"gulp", at + Vector3.UP * 1.5)
		if randf() < T.burps:
			after(randf_range(1.5, 3.5), func() -> void: Audio.play(&"burp", body.eyes()))
	if person.pill != &"" and person.pill != was[2]:
		Audio.play(&"pill_swallow", body.eyes())


func _falls(body: Player) -> void:
	if randf() < 0.5:
		Audio.play(&"grunt_hurt", body.eyes())
	after(T.falls_after, func() -> void:
		if is_instance_valid(body):
			Audio.play(&"fall_wood" if body.ride != null else &"fall_ground", body.global_position))


func keeper_speaks(keeper: Keeper, angry: bool) -> void:
	var voice: StringName = KEEPERS.get(keeper.kind, &"keeper_gas")
	Audio.play(StringName("%s_angry" % voice) if angry else voice, keeper.mouth())


## What beer and pills do then, they say themselves.
func follow(effects: Effects) -> void:
	effects.hiccuped.connect(func(who: Player) -> void: Audio.play(&"hiccup", who.eyes()))
	effects.effect_started.connect(_pill.bind(true))
	effects.effect_ended.connect(_pill.bind(false))
	effects.changed_places.connect(func(who: Player, with: Node3D) -> void:
		if with != null:
			Audio.play(&"pill_places_on", who.global_position + Vector3.UP)
			after(0.05, func() -> void: Audio.play(&"pill_places_on", with.global_position + Vector3.UP)))


func _pill(body: Player, pill: StringName, on: bool) -> void:
	var family: StringName = PILLS.get(pill, &"")
	if family == &"" or family in ONLY_HIS and not body.is_mine:
		return
	var id := StringName("%s_%s" % [family, "on" if on else "off"])
	if on or family != &"pill_legs":
		after(0.4 if on else 0.0, func() -> void:
			if is_instance_valid(body):
				Audio.play(id, null if body.is_mine else body.global_position))


## By what he does, not by the pill: whoever joins late never hears that it began.
func _hovers(body: Player) -> void:
	if body.floating == _hover.has(body.authority):
		return
	if body.floating:
		_hover[body.authority] = Audio.loop(&"float_hover", body)
		_hover[body.authority].to(1.0, 2.0)
	else:
		_hover[body.authority].end(0.3)
		_hover.erase(body.authority)
