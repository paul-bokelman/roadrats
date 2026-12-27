extends SmokeTest
## Two copies in one truck over a bad line: tools/net_smoke.sh radio. The host turns the radio on before the client is there;
## the client joins and hears the same bar; he turns it from the passenger's seat; then a rare piece for both.

const SAME := 0.35                  ## seconds two copies may be apart: nobody hears both

var place: TripPlace
var me: Player

var _role := option("role")
var _parts: Array[String] = []
var _heard: Array = []              ## host: what the client heard, and when
var _joined := false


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


func so_far() -> String:
	return "%s %s" % [_parts, _heard]


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready() and place.players.me() != null


## What comes out of the radio here, by the time of day: both run on this computer.
func _now() -> Array:
	var radio := place.music.radio
	var slot := radio.stations[radio.station].programme.at(place.music.clock.seconds)
	return [Time.get_unix_time_from_system(), radio.power, radio.station, radio.turns,
			slot.stream.resource_path if slot != null else "", slot.from if slot != null else 0.0]


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	me = place.players.me()
	var radio := place.music.radio
	(place.truck.seats._seats[0] as Seat).door.use(me)
	place.music.clock.seconds = 137.0
	radio.uses[0].use(me)
	radio.uses[1].use(me)
	check(radio.is_on() and radio.station == 1, "the host turns it on, and on to the second station")
	check(await until(func() -> bool: return _joined, FIRST_WAIT), "the client is here")
	check(await until(func() -> bool: return not _heard.is_empty()), "he says what he hears")
	_compare("joining late")
	_tell("turn")
	check(await until(func() -> bool: return radio.station == 2), "he changes the station from his seat")
	check(_friends_hand() == radio._knobs[1], "and his hand is seen going to the dial")
	await _ask("after retuning")
	_tell("quiet")
	check(await until(func() -> bool: return radio.power == TruckRadio.Power.QUIET), "he turns it down")
	await _ask("turned down")
	_tell("outside")
	await pause(2.0)
	check(radio.station == 2, "from outside he can't")
	place.music.rare.set_physics_process(false)          # (the moment for one comes by hand)
	place.music.rare._start()
	check(await until(func() -> bool: return "rare" in _parts), "he hears the rare piece too")
	place.music.rare.make_way()
	check(await until(func() -> bool: return "gone" in _parts), "and it leaves for him too")
	_tell("done")
	await pause(0.5)


func _friends_hand() -> Node3D:
	for id: int in place.players.of_id:
		if id != Net.my_id():
			return (place.players.of_id[id].look as PlayerFigure)._touched
	return null


func _ask(what: String) -> void:
	await pause(2.5)
	_heard = []
	_tell("say")
	check(await until(func() -> bool: return not _heard.is_empty()), "he says what he hears %s" % what)
	_compare(what)


func _compare(what: String) -> void:
	var mine := _now()
	for i in [1, 2, 3, 4]:
		check(mine[i] == _heard[i], "%s: the same (%s, %s)" % [what, mine[i], _heard[i]])
	var off := ((mine[5] as float) - (_heard[5] as float)) - ((mine[0] as float) - (_heard[0] as float))
	print("[measured] radio, %s: %.0f ms apart" % [what, off * 1000.0])
	check(absf(off) < SAME, "%s: the same bar" % what)


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func begin(part: String) -> void:
	_parts.append(part)
	if part == "say" and _role == "client":
		_say()


func ask_note(heard: Array) -> void:
	_heard = heard


func ask_say(part: String) -> void:
	_parts.append(part)


func _say() -> void:
	Net.ask_host(self, &"ask_note", [_now()])


func _client() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here(), FIRST_WAIT), "joined over the bad line")
	me = place.players.me()
	var radio := place.music.radio
	check(await until(func() -> bool: return radio.is_on()), "the radio plays here too")
	await pause(MusicClock.TELLS_EVERY * 2.0 + 1.0)       # (the first word of the clock comes late: it was busy)
	_say()
	check(await until(func() -> bool: return "turn" in _parts), "my turn")
	var seat := place.truck.seats._seats[1] as Seat
	me.put_at(place.truck.now * Transform3D(Basis.IDENTITY, seat.way_out + Vector3(-0.3, 0.4, 0.0)))
	await pause(0.7)
	Net.ask_host(me, &"ask_use", [seat.door])
	check(await until(func() -> bool: return me.seat != null), "in the passenger's seat")
	Net.ask_host(me, &"ask_use", [radio.uses[1]])
	check(await until(func() -> bool: return radio.station == 2), "another station")
	check(await until(func() -> bool: return "quiet" in _parts), "now down")
	Net.ask_host(me, &"ask_use", [radio.uses[0]])
	check(await until(func() -> bool: return "outside" in _parts), "out")
	Net.ask_host(place.truck.seats, &"ask_get_out")
	check(await until(func() -> bool: return me.seat == null), "outside")
	Net.ask_host(me, &"ask_use", [radio.uses[1]])
	check(await until(func() -> bool: return place.music.rare._air.is_playing()), "a guitar from nowhere")
	Net.ask_host(self, &"ask_say", ["rare"])
	check(await until(func() -> bool: return not place.music.rare._air.is_playing(), 6.0), "gone again")
	Net.ask_host(self, &"ask_say", ["gone"])
	check(await until(func() -> bool: return "done" in _parts), "done")
