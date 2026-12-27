extends TrackSuite
## Beer and pills: they start, add up, wear off, are eaten away, and are the same on two machines.

const DELTA := 1.0 / 120.0

const DRIVES := 3000              ## steps: 25 s, several times there and back

var run: Run
var effects: Effects


## The rules' own numbers; who: how many are aboard.
func _begin(pill := &"legs", crew := 2) -> void:
	var tuning := RunTuning.standard().duplicate() as RunTuning
	tuning.pills.assign([pill])
	var whose: Array[String] = ["0", "1", "2"]
	run = Run.start(RunTestKit.route(), whose.slice(0, crew), 7, tuning)
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(8, 0.05, 40)))
	effects = _effects_for(run, track.players)


func _effects_for(of: Run, players: Players) -> Effects:
	var made := Effects.create()
	add_child(made)
	made.setup(of, players, of._tuning)
	return made


func _drink(bottles: int) -> void:
	for i in bottles:
		check(run.drink_beer("0"), "a bottle")


## The run goes on while the game does.
func _wait(time: float) -> void:
	for i in roundi(time * 10.0):
		run.advance(0.1, 0.0, 100.0)
		await seconds(0.1)


## Only the clock.
func _later(time: float) -> void:
	RunTestKit.wait(run, time)
	await steps(4)


func _beer() -> BeerEffect:
	for effect: Effect in effects.of(me).effects:
		if effect is BeerEffect:
			return effect as BeerEffect
	return null


func test_every_pill_of_ours_loads() -> void:
	eq(Content.ids(&"pill").size(), 6, "pills")
	for def: PillDef in Content.all(&"pill"):
		check(def.make() != null and not def.words.is_empty(), "%s does something and says so" % def.id)


func test_beer_builds_up_and_wears_off() -> void:
	_begin()
	eq(effects.of(me).effects.size(), 0, "sober")
	_drink(1)
	await _wait(4.5)
	near(_beer().strength, 0.25, "one bottle", 0.02)
	_drink(1)
	await _wait(4.5)
	near(_beer().strength, 0.5, "two", 0.02)
	await _later(130.0)
	await _wait(4.0)
	eq(effects.of(me).effects.size(), 0, "worn off")
	check(not effects.screen.visible, "and nothing is drawn over the picture")


func test_food_sobers_him_up() -> void:
	_begin()
	_drink(3)
	run.swallow_pill("0")
	await _wait(3.0)
	eq(effects.of(me).effects.size(), 2, "beer and a pill add up")
	run.eat("0")
	await _wait(4.0)
	eq(effects.of(me).effects.size(), 0, "nothing left")


func test_drunk_feet_answer_late_and_go_too_far() -> void:
	_begin()
	var beer := BeerEffect.new()
	beer.player = me
	beer.effects = effects
	beer.strength = 0.45                # (below stumbling)
	var asked := PlayerIntent.new()
	var most := 0.0
	for i in 12:
		asked.move = Vector2(0.6, 0)
		beer.steer(asked, DELTA)
	check(asked.move.x < 0.4, "a tenth of a second later he has hardly begun: %.2f" % asked.move.x)
	for i in 240:
		asked.move = Vector2(0.6, 0)
		beer.steer(asked, DELTA)
		most = maxf(most, asked.move.x)
	check(most > 0.63, "and then he goes too far: %.2f" % most)
	var turned := 0.0
	turned += beer.aim(Vector2(1.0, 0.0), 1.0 / 60.0).x
	check(turned < 0.2, "so do his eyes")
	for i in 240:
		turned += beer.aim(Vector2.ZERO, 1.0 / 60.0).x
	near(turned, 1.0, "but they get there", 0.08)


func test_as_drunk_as_can_be_he_walks_off_and_falls() -> void:
	_begin()
	_drink(4)
	await _later(10.5)
	var from := me.global_position
	check(await _until_down(8.0), "he falls over")
	check(me.global_position.distance_to(from) > 2.0, "somewhere else: %.1f m" % me.global_position.distance_to(from))
	check(effects.of(me).view.lids > 0.9, "with his eyes shut")
	await _wait(5.0)
	check(not me.down and effects.of(me).view.lids < 0.5, "and wakes up")


func _until_down(time: float) -> bool:
	for i in roundi(time * 10.0):
		await _wait(0.1)
		if me.down:
			return true
	return false


func test_legs_run_by_themselves_until_the_pill_wears_off() -> void:
	_begin(&"legs")
	run.swallow_pill("0")
	await _wait(3.5)
	var speed := Vector2(me.velocity.x, me.velocity.z).length()
	near(speed, me.tuning.run_speed, "nobody asked him to", 0.2)
	await _later(60.0)
	await _wait(2.5)
	check(me.velocity.length() < 0.1, "he stands again")


func test_legs_keep_the_foot_on_the_gas() -> void:
	_begin(&"legs")
	truck.seats.sit(0, me)
	run.swallow_pill("0")
	await _wait(5.0)
	check(truck.forward_speed() > 8.0, "off it goes: %.1f" % truck.forward_speed())
	var before := truck.forward_speed()
	wants.move = Vector2(0, 1)
	await _wait(1.5)
	check(truck.forward_speed() > before, "his foot won't go to the brake")
	wants.jump_held = true
	check(await until(func() -> bool: return truck.forward_speed() < 2.0, 10.0), "only the handbrake helps")


func test_small_is_small_for_everybody_and_he_grows_again() -> void:
	_begin(&"small")
	var tall := me.eye_height()
	run.swallow_pill("0")
	await _wait(2.0)
	near(me.eye_height(), tall * 0.5, "his eyes", 0.02)
	near(me.body_height(), 0.8, "his shape", 0.02)
	check(effects.of(me).voice.pitch > 1.4 and effects.of(me).voice.others < 0.85, "he squeaks, they rumble")
	run.eat("0")
	await _wait(2.5)
	near(me.eye_height(), tall, "as before")
	near((load("res://characters/player_tuning.tres") as PlayerTuning).eye_height, tall, "and nobody else's numbers were touched")


func test_strange_is_what_he_sees_and_hears() -> void:
	_begin(&"strange")
	var plain := AudioServer.get_bus_effect_count(0)
	run.swallow_pill("0")
	await _wait(1.0)
	check(effects.of(me).view.strange < 0.1, "it creeps in")
	await _later(28.0)
	await _wait(1.0)
	check(effects.of(me).view.strange > 0.95 and effects.screen.visible, "other colours")
	eq(AudioServer.get_bus_effect_count(0), plain + 4, "everything he hears is warped")
	run.eat("0")
	await _wait(3.5)
	check(not effects.screen.visible, "the right ones again")
	eq(AudioServer.get_bus_effect_count(0), plain, "and the right sounds")


func test_float_takes_him_up_and_lets_him_fall() -> void:
	_begin(&"float")
	run.swallow_pill("0")
	var ground := me.global_position.y
	await _wait(8.0)
	check(me.floating and me.global_position.y > ground + 1.5, "up he goes: %.1f m" % (me.global_position.y - ground))
	run.eat("0")
	await _wait(3.0)
	check(not me.floating and me.global_position.y < ground + 0.3, "food brings him down")


func test_everybody_hears_of_it() -> void:
	_begin(&"places", 1)
	var heard: Array[String] = []
	effects.says = func(words: String) -> void: heard.append(words)
	effects.effect_started.connect(func(_who: Player, pill: StringName) -> void: heard.append("+" + pill))
	effects.effect_ended.connect(func(_who: Player, pill: StringName) -> void: heard.append("-" + pill))
	effects.hiccuped.connect(func(_who: Player) -> void:
		if "hic" not in heard:
			heard.append("hic"))
	run.swallow_pill("0")
	await _wait(5.0)
	eq(heard.size(), 3, "it begins, with its words, and nobody is near: %s" % [heard])
	await _later(6.0)
	eq(heard.back(), "-places", "and is over")
	_drink(4)
	await _wait(9.0)
	check("hic" in heard, "hiccups")


func test_places_puts_whoever_was_on_the_planks_at_the_wheel() -> void:
	_begin(&"places")
	var other := Player.create(1, 1, true)       # (both of them ours, so that both can be put somewhere)
	add_child(other)
	var planks := Vector3(0.0, truck.deck_height, -1.3)
	other.put_on(truck, Transform3D(Basis.IDENTITY, planks))
	track.players.of_id[2] = other
	effects._hear()
	truck.seats.sit(0, me)
	run.swallow_pill("0")
	await _wait(Effect.TUNING.places_after - 0.6)
	check(truck.seats.driver() == me, "not yet")
	await _wait(1.2)
	check(truck.seats.driver() == other, "the other one drives now")
	check(me.seat == null and me.ride == truck and me.in_frame().origin.distance_to(planks) < 0.6, "and he is on the planks: %s" % me.in_frame().origin)
	track.players.of_id.erase(2)


func test_mouths_are_swapped_and_given_back() -> void:
	var voices := EffectVoices.new()
	var said: Dictionary[int, Node3D] = {}
	voices.place = func(id: int, mouth: Node3D) -> void: said[id] = mouth
	var bodies: Dictionary[int, Player] = {1: me, 2: friend(Vector3(3, 0.1, 40)), 3: friend(Vector3(5, 0.1, 40), 2)}
	voices.swap([1] as Array[int], bodies, {1: 60})
	eq(said.size(), 2, "two speak out of another")
	var other := 2 if said.has(2) else 3
	check(said[1] == bodies[other] and said[other] == me, "each out of the other")
	eq([voices.voice_in(1, me), voices.voice_in(other, bodies[other])], [other, 1], "whose voice is in whom")
	voices.swap([] as Array[int], bodies, {})
	check(said[1] == me and said[other] == bodies[other], "each has his own again")
	voices.tiger_mouth = track
	voices.swap([1] as Array[int], {1: me, 2: bodies[2]} as Dictionary[int, Player], {1: 60})
	check(said[1] == track, "with two aboard it is the tiger who speaks")
	eq(voices.voice_in(1, me), 0, "and he moves his mouth in vain")


func test_a_bent_voice_gets_a_bus_and_loses_it_again() -> void:
	var voices := EffectVoices.new()
	var before := AudioServer.bus_count
	voices.pitch(5, 1.5)
	eq(AudioServer.bus_count, before + 1, "a bus of its own")
	voices.pitch(5, 1.0)
	eq([AudioServer.bus_count, voices.bus_of(5)], [before, EffectVoices.UNDER], "no longer")


## The other machine hears of the run twice a second, and late; a third one only comes now.
func test_two_machines_agree() -> void:
	_begin(&"small")
	_drink(4)
	run.swallow_pill("0")
	var copy := Run.start(RunTestKit.route(), ["0", "1"], 7, run._tuning)
	var there := _effects_for(copy, _seen())
	for i in 40:
		run.advance(0.1, 0.0, 100.0)
		if i % 5 == 0:
			copy.apply_data(bytes_to_var(var_to_bytes(run.to_data())))
		await seconds(0.1)
	_compare(there, "the copy")
	var late_run := Run.start(RunTestKit.route(), ["0", "1"], 7, run._tuning)
	late_run.apply_data(bytes_to_var(var_to_bytes(run.to_data())))
	_compare(_effects_for(late_run, _seen()), "who comes late", 0.35)


## Him, as another machine has him.
func _seen() -> Players:
	var players := Players.new()
	var puppet := Player.create(0, 1, false)
	add_child(puppet)
	players.of_id = {1: puppet}
	tree_exiting.connect(players.free)
	return players


func _compare(there: Effects, who: String, within := 0.06) -> void:
	near(there.now(), effects.now(), "%s: the time" % who, 0.6)
	var here := effects.of(me).effects
	var his := there._affected[1].effects
	eq(his.size(), here.size(), "%s: as many effects" % who)
	for i in mini(his.size(), here.size()):
		check(his[i].get_script() == here[i].get_script(), "%s: the same ones" % who)
		near(his[i].strength, here[i].strength, "%s: as strong" % who, within)


func test_less_wobble_keeps_the_trouble() -> void:
	_begin()
	_drink(4)
	await _later(20.0)
	await _wait(1.0)
	near(_rolled(), effects.of(me).view.turn.z, "the horizon rolls", 0.004)
	Settings.steady_screen = true
	await steps(6)
	var view := effects.of(me).view
	near(_rolled(), view.turn.z * Effect.TUNING.steady_sway, "a hint of it", 0.004)
	Settings.steady_screen = false


## The same driver on the same road, with more and more beer: how far he gets from the middle.
func test_a_drunk_driver_weaves_more_with_every_bottle() -> void:
	var off := PackedVector2Array()
	for bottles in 4:
		off.append(await _drive(mini(bottles, 1)))
	print("  off the middle of the road with 0, 1, 2 and 3 beers, on average and at worst: ", off)
	check(off[1].x > off[0].x and off[2].x > off[1].x and off[3].x > off[2].x, "worse with every bottle")
	check(off[3].y > 1.5, "three: all over the road")


func _drive(bottles: int) -> Vector2:
	if effects == null:
		_begin()
		truck.seats.sit(0, me)
	_drink(bottles)
	await _later(9.0)
	track.place(700.0, 18.0)
	var driver := track.drive(700.0)
	var hands := truck.script_controls
	var most := 0.0
	var sum := 0.0
	for i in DRIVES:
		truck.script_controls = null
		wants.move = Vector2(hands.steer, -hands.go)
		if i % 12 == 0:
			run.advance(0.1, 0.0, 100.0)
		await steps(1)
		var off := truck.global_position.distance_to(track.road.at(driver.along))
		most = maxf(most, off)
		sum += off
	driver.let_go()
	return Vector2(sum / DRIVES, most)


func _rolled() -> float:
	return me.local.view.global_basis.get_euler().z
