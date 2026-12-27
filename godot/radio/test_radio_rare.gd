extends TestSuite
## When a rare piece comes and when it makes way. Time is passed by hand.

const STEP := 0.25

var rare: RarePieces
var tuning := RadioTuning.standard()


func _ready() -> void:
	rare = RarePieces.new()
	add_child(rare)
	rare.set_physics_process(false)
	rare.chance = func() -> float: return 0.0
	rare.moment.speed = 15.0
	rare.moment.evening = 0.4


## Returns how many seconds until one plays; INF: none did.
func _wait(most: float) -> float:
	for i in int(most / STEP):
		if rare.is_playing():
			return i * STEP
		rare.step(STEP)
	return INF


func test_after_eight_to_sixteen_minutes_and_never_twice() -> void:
	var count := RarePieces.new()._pieces.size()
	for i in count:
		var waited := _wait(1200.0)
		check(waited >= 480.0 and waited <= 961.0, "piece %d after %.0f s" % [i + 1, waited])
		var plays := 0.0
		while rare.is_playing():
			rare.step(STEP)
			plays += STEP
		check(plays > 30.0 and plays < 75.0, "for %.0f s" % plays)
	rare.played.sort()
	eq(rare.played, range(count), "each once")
	eq(_wait(3000.0), INF, "and then no more")


func test_only_in_a_quiet_moment() -> void:
	var spoils: Dictionary[String, Callable] = {
		"standing": func(now: RarePieces.Moment) -> void: now.speed = 3.0,
		"at midday": func(now: RarePieces.Moment) -> void: now.evening = 0.1,
		"near a place": func(now: RarePieces.Moment) -> void: now.to_place = 200.0,
		"with the radio on": func(now: RarePieces.Moment) -> void: now.other_music = true,
		"in a crisis": func(now: RarePieces.Moment) -> void: now.crisis = true,
		"while somebody speaks": func(now: RarePieces.Moment) -> void: now.voices = true,
	}
	for what: String in spoils:
		rare.moment = RarePieces.Moment.new()
		rare.moment.speed = 15.0
		rare.moment.evening = 0.4
		spoils[what].call(rare.moment)
		eq(_wait(1500.0), INF, "none %s" % what)


func test_a_crisis_or_other_music_ends_it_and_the_wait_begins_again() -> void:
	for spoil: StringName in [&"crisis", &"other_music"]:
		check(_wait(1200.0) < INF, "one plays")
		await steps(10)
		check(rare._air.is_playing(), "and is heard")
		rare.moment.crisis = spoil == &"crisis"
		rare.moment.other_music = spoil == &"other_music"
		rare.step(STEP)
		check(not rare.is_playing(), "over")
		check(await until(func() -> bool: return not rare._air.is_playing(), 4.0), "silent within four seconds")
		rare.moment.crisis = false
		rare.moment.other_music = false
		var waited := _wait(1200.0)
		check(waited >= 480.0, "the next one %.0f s later" % waited)
		rare._stop()


func test_it_makes_way_for_a_hero_sound() -> void:
	check(_wait(1200.0) < INF, "one plays")
	rare.make_way()
	check(not rare.is_playing(), "it leaves")
	rare._quiet = 5000.0
	rare._calm = 100.0
	rare._until_asked = 0.0
	check(_wait(100.0) >= 19.5, "none within 20 s after one")


func test_one_chance_in_three_a_minute_and_two_later_in_the_day() -> void:
	for late: bool in [false, true]:
		var asked: Array[int] = [0]
		rare.chance = func() -> float:
			asked[0] += 1
			return 0.5
		rare.moment.evening = 0.8 if late else 0.4
		rare._begin_waiting()
		var waited := _wait(1560.0)
		if late:
			eq([waited < 961.0, asked[0]], [true, 2], "a half is enough late in the day")
		else:
			eq(waited, INF, "but not before")
			check(asked[0] >= 9 and asked[0] <= 19, "asked once a minute: %d" % asked[0])


func test_who_comes_late_hears_the_rest() -> void:
	rare.begin(2, 30.0)
	await steps(12)
	near(rare._air._time, 30.1, "from where it is", 0.1)
	check(rare._air._player.volume_db > -4.0, "as loud as for the others")
