extends TestSuite
## When a rare piece comes, when the sunset's does, and when they make way. Time is passed by hand.

const STEP := 0.25

var rare: RarePieces
var tuning := RadioTuning.standard()
var sunset := tuning.sunset_piece - 1


func _ready() -> void:
	rare = RarePieces.new()
	add_child(rare)
	rare.set_physics_process(false)
	rare.chance = func() -> float: return 0.0
	rare.moment.speed = 15.0
	rare.moment.day = 0.4


## Returns how many seconds until one plays; INF: none did.
func _wait(most: float) -> float:
	for i in int(most / STEP):
		if rare.is_playing():
			return i * STEP
		rare.step(STEP)
	return INF


func _plays_out() -> float:
	var plays := 0.0
	while rare.is_playing():
		rare.step(STEP)
		plays += STEP
	return plays


func test_one_after_four_to_seven_minutes_and_no_second() -> void:
	var waited := _wait(600.0)
	check(waited >= tuning.rare_waits.x and waited <= tuning.rare_waits.y + 1.0, "after %.0f s" % waited)
	var plays := _plays_out()
	check(plays > 30.0 and plays < 75.0, "for %.0f s" % plays)
	check(rare.played.size() == 1 and sunset not in rare.played, "one of the ordinary ones: %s" % [rare.played])
	eq(_wait(3000.0), INF, "and then no more in this run")


func test_the_ordinary_ones_never_take_the_sunsets_piece() -> void:
	var drawn: Dictionary[int, bool] = {}
	for i in 40:
		rare.played.clear()
		rare.chance = func() -> float: return i / 40.0
		rare._start()
		drawn[rare._now] = true
		rare._begin_waiting()
	check(not drawn.has(sunset), "never number %d" % tuning.sunset_piece)
	eq(drawn.size(), rare._pieces.size() - 1, "any of the others")


func test_only_in_a_quiet_moment() -> void:
	var spoils: Dictionary[String, Callable] = {
		"standing": func(now: RarePieces.Moment) -> void: now.speed = 3.0,
		"at midday": func(now: RarePieces.Moment) -> void: now.day = 0.1,
		"just before the sunset": func(now: RarePieces.Moment) -> void: now.day = 0.74,
		"at night": func(now: RarePieces.Moment) -> void: now.day = 0.95,
		"near a place": func(now: RarePieces.Moment) -> void: now.to_place = 200.0,
		"with the radio on": func(now: RarePieces.Moment) -> void: now.other_music = true,
		"in a crisis": func(now: RarePieces.Moment) -> void: now.crisis = true,
		"while somebody speaks": func(now: RarePieces.Moment) -> void: now.voices = true,
	}
	for what: String in spoils:
		rare.moment = RarePieces.Moment.new()
		rare.moment.speed = 15.0
		rare.moment.day = 0.4
		spoils[what].call(rare.moment)
		eq(_wait(1500.0), INF, "none %s" % what)


func test_the_sunset_has_its_piece_once_wherever_they_are() -> void:
	rare.moment.speed = 0.0                    # standing, talking, beside a stop, a minute into the run
	rare.moment.voices = true
	rare.moment.to_place = 20.0
	rare.moment.day = tuning.sunset_day.x - 0.01
	eq(_wait(60.0), INF, "not before the sun goes")
	rare.moment.day = tuning.sunset_day.x
	check(_wait(1.0) < 1.0, "at once when it does")
	eq(rare._now, sunset, "the piece kept for it")
	var plays := _plays_out()
	check(plays > 60.0 and plays / 1080.0 < 0.9 - tuning.sunset_day.y, "%.0f s: over before dusk even in an 18 minute run" % plays)
	eq(_wait(120.0), INF, "and never again")


func test_the_sunsets_piece_waits_out_a_crisis_a_radio_and_a_hero_sound() -> void:
	rare.moment.day = tuning.sunset_day.x + 0.01
	for spoil: StringName in [&"crisis", &"other_music"]:
		rare.moment.set(spoil, true)
		eq(_wait(30.0), INF, "none: %s" % spoil)
		rare.moment.set(spoil, false)
	rare.make_way()
	check(_wait(60.0) >= tuning.rare_hero - STEP, "20 s after a hero sound")
	check(rare.is_playing() and rare._now == sunset, "then it comes")
	rare._stop()
	rare.played.clear()
	rare.moment.day = tuning.sunset_day.y + 0.02
	eq(_wait(60.0), INF, "but not once the sun is down")


func test_a_crisis_or_other_music_ends_it_and_the_wait_begins_again() -> void:
	for spoil: StringName in [&"crisis", &"other_music"]:
		rare.played.clear()                    # (a run has one: each spoil is a run of its own)
		check(_wait(600.0) < INF, "one plays")
		await steps(10)
		check(rare._air.is_playing(), "and is heard")
		rare.moment.set(spoil, true)
		rare.step(STEP)
		check(not rare.is_playing(), "over")
		check(await until(func() -> bool: return not rare._air.is_playing(), 4.0), "silent within four seconds")
		rare.moment.set(spoil, false)
		rare.played.clear()
		var waited := _wait(600.0)
		check(waited >= tuning.rare_waits.x, "the wait began again: %.0f s" % waited)
		rare._stop()


func test_it_makes_way_for_a_hero_sound() -> void:
	check(_wait(600.0) < INF, "one plays")
	rare.make_way()
	check(not rare.is_playing(), "it leaves")
	rare.played.clear()
	rare._quiet = 5000.0
	rare._calm = 100.0
	rare._until_asked = 0.0
	check(_wait(100.0) >= 19.5, "none within 20 s after one")


func test_one_chance_in_three_every_half_minute_and_two_later_in_the_day() -> void:
	for late: bool in [false, true]:
		var asked: Array[int] = [0]
		rare.chance = func() -> float:
			asked[0] += 1
			return 0.5
		rare.moment.day = 0.6 if late else 0.4
		rare._begin_waiting()
		var waited := _wait(900.0)
		if late:
			eq([waited < tuning.rare_waits.y + 1.0, asked[0]], [true, 2], "a half is enough late in the day")
		else:
			eq(waited, INF, "but not before")
			check(asked[0] >= 15 and asked[0] <= 23, "asked every half minute: %d" % asked[0])


func test_who_comes_late_hears_the_rest() -> void:
	rare.begin(2, 30.0)
	await steps(12)
	near(rare._air._time, 30.1, "from where it is", 0.1)
	check(rare._air._player.volume_db > -4.0, "as loud as for the others")
