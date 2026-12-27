class_name Effects
extends Node
## What beer and pills do, for everybody in a place. The rules decide who has what and until when (Run, RunPerson); this shows
## it, the same on every machine: his own sight and controls on his, his body and his voice on all.
##
##   var effects := Effects.create()
##   add_child(effects)
##   effects.setup(run, players)
##
## It works after everything else in a picture has been placed, so it adds to the camera and the body without either knowing.

signal hiccuped(player: Player)
signal effect_started(player: Player, pill: StringName)
signal effect_ended(player: Player, pill: StringName)       ## the pill is over; what is left of it fades
signal changed_places(player: Player, with: Node3D)         ## a friend or the tiger. null: nobody was near

var tuning: RunTuning
var voices := EffectVoices.new()
var says := Callable()              ## (words): on this machine's screen
var loudness := Callable()          ## (player_id) -> float: how loud he talks now

var _run: Run
var _players: Players
var _affected: Dictionary[int, Affected] = {}
var _now := 0.0
var _blinked := -INF

@onready var screen: EffectScreen = $Screen


static func create() -> Effects:
	return (load("res://effects/effects.tscn") as PackedScene).instantiate() as Effects


func setup(run: Run, players: Players, by_rules := RunTuning.standard()) -> void:
	_run = run
	_players = players
	tuning = by_rules
	_now = run.now
	run.person_changed.connect(func(_who: String) -> void: _hear())
	Net.player_joined.connect(func(_who: NetPlayer) -> void: _hear.call_deferred())
	Net.player_left.connect(func(_who: NetPlayer) -> void: _hear.call_deferred())
	_hear()


## The run's time, going evenly: the copies only hear of it now and then.
func now() -> float:
	return _now


func say(words: String) -> void:
	if says.is_valid():
		says.call(words)


## Everybody but him.
func others(than: Player) -> Array[Player]:
	var out: Array[Player] = []
	for id: int in _affected:
		if _affected[id].player != than:
			out.append(_affected[id].player)
	return out


## The real one, or null.
func tiger() -> Tiger:
	return voices.tiger_mouth as Tiger


## Host: the rules hear where it is now.
func move_tiger(into_cage: bool) -> void:
	_run.move_tiger(into_cage)


## Every machine: two have just been put in each other's place, or nobody was there to do it with.
func hear_places(who: Player, with: Node3D) -> void:
	if who == null:
		return
	changed_places.emit(who, with)
	if with == null:
		if who.is_mine:
			say("Nothing. How sad.")
	elif who.is_mine or with is Player and (with as Player).is_mine:
		_blinked = _now


## 0 to 1: how far his eyes are shut, because he has just been put somewhere else.
func blinks() -> float:
	return clampf(1.0 - (_now - _blinked) / Effect.TUNING.places_blink, 0.0, 1.0)


func of(player: Player) -> Affected:
	return _affected.get(player.authority)


func _hear() -> void:
	if absf(_run.now - _now) > 1.0:
		_now = _run.now
	for id: int in _affected.keys():
		if not _players.of_id.has(id) or _players.of_id[id] != _affected[id].player:
			_affected[id].forget()
			_affected.erase(id)
	for id: int in _players.of_id:
		var player := _players.of_id[id]
		var person := _run.person(str(player.slot))
		if person == null:
			continue
		if not _affected.has(id):
			_affected[id] = Affected.new(player, self)
		_affected[id].hear(person)
	_swap_mouths()


func _process(delta: float) -> void:
	if _run == null:
		return
	_now += delta
	var off := _run.now - _now
	_now = _run.now if absf(off) > 1.0 else _now + off * minf(delta, 1.0)
	for id: int in _affected:
		_affected[id].step(delta)
	_sound()


## How he sounds is his own business; how the others sound to him, too.
func _sound() -> void:
	var ears := 1.0
	for id: int in _affected:
		if _affected[id].player.is_mine:
			ears = _affected[id].voice.others
			voices.warp(_affected[id].view.strange, _now)
	for id: int in _affected:
		if not _affected[id].player.is_mine:
			voices.pitch(id, _affected[id].voice.pitch * ears)
	if loudness.is_valid():
		for id: int in _affected:
			_flap(_affected[id].player, id)


## The mouth goes with the voice that comes out of it.
func _flap(player: Player, id: int) -> void:
	var look := player.look as PlayerFigure
	if look != null:
		var whose := voices.voice_in(id, player)
		look.figure.loudness = loudness.call(whose) if whose != 0 else 0.0


func _swap_mouths() -> void:
	var swapped: Array[int] = []
	var bodies: Dictionary[int, Player] = {}
	var since: Dictionary[int, int] = {}
	for id: int in _affected:
		var person := _run.person(str(_affected[id].player.slot))
		if not person.here or not person.is_alive():
			continue
		bodies[id] = _affected[id].player
		if person.pill == &"swapped":
			swapped.append(id)
			since[id] = roundi(person.pill_until)
	swapped.sort()
	voices.swap(swapped, bodies, since)


func _exit_tree() -> void:
	for id: int in _affected:
		_affected[id].forget()
	_affected.clear()
	voices.forget()
