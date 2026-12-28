extends SmokeTest
## Two copies take the same pills over a bad line: tools/net_smoke.sh effects. The host is small and drunk before the client's
## place stands (he comes late). Then the client gets every pill in turn, and beer; both check what they see of him.

const WAITS_FOR_A_SLOT := 900.0
const PILLS: Array[StringName] = [&"small", &"float", &"legs", &"strange", &"swapped", &"places"]

var yard: EffectsYard
var effects: Effects
var me: Player
var friend: Player

var _role := option("role")
var _events: Array[String] = []
var _part := ""
var _checked := ""                  ## host: the last part the client has seen
var _hiccups := PackedFloat64Array()        ## the client's, by the clock on the wall
var _theirs := PackedFloat64Array()
var _changed: Array[Player] = []     ## who has changed places with somebody, as this machine heard it


func _ready() -> void:
	Net.place_requested.connect(_on_place_requested)
	Net.session_started.connect(func() -> void: _events.append("started" if _role != "host" else "in"))
	Net.session_ended.connect(func(_why: String) -> void: _events.append("ended"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.player_joined.connect(func(_who: NetPlayer) -> void: _events.append("joined"))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = _role
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	var out := "%s, part %s" % [_events, _part]
	for who: Player in Player.everyone:
		out += "; %s on %s at %s, size %.2f%s, has %s" % [who.name, who.ride, who.in_frame().origin.snappedf(0.01), who.size, " floating" if who.floating else "",
				effects.of(who).effects.map(func(each: Effect) -> String: return each.get_script().get_global_name()) if effects != null and effects.of(who) != null else "?"]
	return out


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	yard = EffectsYard.make()
	add_child(yard)
	me = yard.me
	me.local.input.script_intent = PlayerIntent.new()
	effects = Effects.create()
	effects.name = "Effects"
	yard.add_child(effects)
	effects.setup(yard.run, yard.track.players, yard.rules)
	effects.changed_places.connect(func(who: Player, with: Node3D) -> void:
		if with != null:
			_changed.append(who))
	effects.hiccuped.connect(func(who: Player) -> void:
		if who.slot == 1:
			_hiccups.append(Time.get_unix_time_from_system()))
	Net.place_ready()


# --- The host ----------------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"yard", {}, true)
	check(await until(func() -> bool: return "joined" in _events, WAITS_FOR_A_SLOT), "the client is on his way")
	me.put_at(Transform3D(Basis.IDENTITY, yard.track.truck.global_position + Vector3(4.0, 0.0, 0.0)))
	_give("0", &"small")
	yard.run.drink_beer("0")
	yard.run.drink_beer("0")
	check(await until(func() -> bool: return "ready" in _events, WAITS_FOR_A_SLOT), "the client is here")
	friend = _other()
	yard.run.join("1")
	await _part_is("late")
	me.put_at(Transform3D(Basis.IDENTITY, yard.track.truck.global_position + Vector3(60.0, 0.0, 0.0)))      # (out of reach of a swap)
	yard.run.eat("0")
	for pill: StringName in PILLS:
		if pill == &"places":                # (within reach of a swap again)
			me.put_at(Transform3D(Basis.IDENTITY, yard.track.truck.global_position + Vector3(4.0, 0.0, 0.0)))
			await pause(0.5)
		_give("1", pill)
		_begin(pill)
		check(await until(func() -> bool: return _shows(pill, friend), 14.0), "%s: I see it on him" % pill)
		check(await until(func() -> bool: return _checked == pill, 14.0), "%s: so does he" % pill)
		yard.run.eat("1")
		await pause(3.0)
	for i in 4:
		yard.run.drink_beer("1")
	_hiccups.clear()
	_begin(&"beer")
	check(await until(func() -> bool: return effects.of(friend).body.lean.length() > 0.08, 20.0), "he sways")
	check(await until(func() -> bool: return _hiccups.size() >= 2, 25.0), "he hiccups")
	await pause(1.0)
	check(await until(func() -> bool: return _checked == "beer", 20.0), "he feels it too")
	_compare_hiccups()
	await pause(0.3)


func _give(who: String, pill: StringName) -> void:
	yard.run.eat(who)
	yard.rules.pills.assign([pill])
	check(yard.run.swallow_pill(who), "%s gets %s" % [who, pill])


func _part_is(part: StringName) -> void:
	_begin(part)
	check(await until(func() -> bool: return _checked == part, 20.0), "%s: the client agrees" % part)


func _begin(part: StringName) -> void:
	_checked = ""
	Net.tell_all(self, &"begin", [part])


func ask_checked(part: String, hiccups: PackedFloat64Array) -> void:
	_theirs = hiccups
	_checked = part


func _compare_hiccups() -> void:
	var worst := 0.0
	for at: float in _theirs:
		var off := INF
		for mine: float in _hiccups:
			off = minf(off, absf(mine - at))
		worst = maxf(worst, off)
	print("[measured] host: %d hiccups there, at most %.0f ms apart from here" % [_theirs.size(), worst * 1000.0])
	check(not _theirs.is_empty() and worst < 0.6, "at the same moments")


# --- The client --------------------------------------------------------------------------------------------------------------

func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	check(await until(func() -> bool: return _part == "late", 30.0), "here")
	friend = _other()
	check(await until(func() -> bool: return absf(friend.size - 0.5) < 0.01, 5.0), "he was small before I came: %.2f" % friend.size)
	check(await until(func() -> bool: return effects.of(friend).effects.size() == 2, 5.0), "and drunk")
	_tell_seen()
	yard.track.ride(me, 0.0, -1.0, 0.0, yard.track.truck)
	for pill: StringName in PILLS:
		check(await until(func() -> bool: return _part == pill, 30.0), "%s is next" % pill)
		check(await until(func() -> bool: return _shows(pill, me), 14.0), "%s: I have it" % pill)
		_tell_seen()
	check(await until(func() -> bool: return _part == "beer", 30.0), "beer is next")
	_hiccups.clear()
	check(await until(func() -> bool: return _hiccups.size() >= 2, 25.0), "I hiccup")
	check(effects.of(me).view.double > 0.0, "and see double")
	_tell_seen()
	check(await until(func() -> bool: return "ended" in _events, 30.0), "the host is content")


func _tell_seen() -> void:
	Net.ask_host(self, &"ask_checked", [_part, _hiccups])


func begin(part: StringName) -> void:
	_part = part


# --- Both ----------------------------------------------------------------------------------------------------------------------

func _shows(pill: StringName, who: Player) -> bool:
	match pill:
		&"small": return absf(who.size - 0.5) < 0.01
		&"float": return who.floating and who.global_position.y > 2.2
		&"legs": return who.velocity.length() > 2.0 or who.look is PlayerFigure and (who.look as PlayerFigure).figure.treads > 2.0
		&"strange": return effects.of(who).effects.any(func(each: Effect) -> bool: return each is StrangeEffect) and (not who.is_mine or effects.of(who).view.strange > 0.3)
		&"swapped": return effects.voices._mouths.get(who.authority) == (friend if who == me else me)
		&"places": return who in _changed and who.ride == null
	return false


func _other() -> Player:
	for id: int in yard.track.players.of_id:
		if id != Net.my_id():
			return yard.track.players.of_id[id]
	return null
