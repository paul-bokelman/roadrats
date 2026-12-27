class_name TripHud
extends Node
## Tells the HUD what the run is like: gas, heat, cash, where to, who is in trouble, and what the buttons do to the thing he
## looks at (TripPrompt) and with what he holds (TripHeld). It asks nothing of anybody; Esc opens the pause menu.

const HUD := preload("res://ui/hud/hud.tscn")
const LOOKS_EVERY := 6               ## steps
const GREETS := 7.0                  ## seconds that the first words stay
const PAUSE := preload("res://ui/screens/pause_menu.tscn")

var hud: Hud

var _place: TripPlace
var _look: TripPrompt
var _steps := 0
var _shown := ""                     ## of what he looks at
var _holds := ""
var _said := {}                      ## by player: what is wrong with him
var _since := 0.0                    ## seconds since he sat down, or took what he holds
var _has: Object = null              ## that seat, or thing
var _greeted := false
var _set_off := false


func setup(place: TripPlace) -> void:
	_place = place
	_look = TripPrompt.new(place)
	hud = HUD.instantiate() as Hud
	add_child(hud)
	process_physics_priority = Traveller.PRIORITY + 2
	place.run.changed.connect(_show_run)
	place.run.person_changed.connect(func(_who: String) -> void: _show_crew())
	place.run.truck_changed.connect(_on_truck_changed)
	Net.player_joined.connect(func(_member: NetPlayer) -> void: _show_crew())
	Net.player_left.connect(func(member: NetPlayer) -> void:
		hud.remove_member(member.id)
		_said.erase(member.id))
	Net.voice.talking_changed.connect(hud.set_talking)
	Net.voice.muted_changed.connect(_on_muted)
	place.run.stage_changed.connect(_on_stage)
	place.run.cage_changed.connect(_show_run)
	_show_run()
	_show_crew()
	hud.visibility_changed.connect(_greet)               # (the start menu hides it until he is on his feet)
	_greet.call_deferred()


## What this is about, once, to whoever is there from the start.
func _greet() -> void:
	if not _greeted and hud.visible and _place.run.stage == Run.Stage.START:
		_greeted = true
		hud.say("Take the tiger to the buyer. Get in and drive!", GREETS)


func _on_stage(stage: Run.Stage) -> void:
	if stage == Run.Stage.ROAD and _place.run.last_stop == 0 and _greeted and not _set_off:
		_set_off = true
		hud.say("Keep the tiger fed and its cage tied down.", GREETS)


## For everybody on this machine.
func say(words: String) -> void:
	hud.say(words)


## Host: only for him.
func tell(player: Player, words: String) -> void:
	Net.tell(player.authority, self, &"say", [words])


func _show_run() -> void:
	var run := _place.run
	var way := _where_to(run)
	hud.show_trip(run.truck.gas / RunTuning.standard().tank, run.truck.heat, run.truck.is_steaming(), run.cash, way[0] as String, way[1] as float)


## Where to, in words, and how far. A cage that lies on the road comes before any stop: without it the run is lost.
static func _where_to(run: Run) -> Array:
	var reach := RunTuning.standard().stop_reach
	var buyer := run.route.buyer()
	if run.tiger.cage == RunTiger.Cage.OFF and run.tiger.in_cage:
		return ["Go back for the cage", absf(run.truck.metres - run.tiger.cage_at)]
	if run.truck.metres >= buyer.metres - reach:
		return ["Stop here: the buyer", -1.0]
	for stop: RunRoute.Place in run.route.stops:
		if stop != buyer and stop.metres > run.truck.metres + reach:
			return ["Next: " + stop.title, stop.metres - run.truck.metres]
	return ["The buyer", buyer.metres - run.truck.metres]


func _show_crew() -> void:
	for member: NetPlayer in Net.crew():
		var person := _place.run.person(TripPlace.who_is(member))
		if person == null:
			continue
		var words := ""
		if not person.is_alive():
			words = "Dead"
		elif person.is_left:
			words = "Left behind"
		elif person.state == RunPerson.State.DOWN:
			words = "Down"
		var mine := member.id == Net.my_id()
		if not mine:
			hud.set_member(member.id, member.name, words)
		if words != _said.get(member.id, ""):
			_said[member.id] = words
			_tell_of(member.name, words, mine)


func _tell_of(who: String, words: String, mine: bool) -> void:
	if words == "Dead" and mine:
		hud.say("You are dead until the next stop." if TripHeld.somebody_lives(_place.run) else "You are dead. Give it a moment.")
	elif words == "Dead":
		hud.say("%s is dead until the next stop." % who)
	elif words == "Left behind":
		hud.say("They left without you." if mine else "You left %s behind." % who)


func _on_muted() -> void:
	hud.say("Your microphone is off." if Net.voice.muted else "Your microphone is on.")


func _on_truck_changed() -> void:
	var truck := _place.run.truck
	if truck.is_empty():
		hud.say("Out of gas. Push!")
	elif truck.boiled:
		hud.say("The engine boils. It needs water, or time.")


# --- What he looks at, and holds ----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var me := _place.players.me() if _place != null else null
	if me == null or me.local == null:
		return
	if me.local.intent.pause and not UiScreen.any_open():
		_pause()
	hud.set_power(Hands.of(me).wind)
	_since += delta
	_steps += 1
	if _steps % LOOKS_EVERY != 0:
		return
	_look.look(me)
	if _look.says() != _shown:
		_shown = _look.says()
		hud.name_thing(_look.names, _look.title, _look.worth)
		if _look.lines.is_empty():
			hud.hide_prompt()
		else:
			hud.show_prompt(_look.lines)
	var main := Hands.of(me).main()
	var holds := main.thing.def.title if main != null else ""
	if holds != _holds:
		_holds = holds
		hud.show_carried(holds, 0)
	var hands := Hands.of(me)
	var has: Object = me.seat if me.seat != null else hands.heavy.thing if hands.heavy.thing != null else hands.haul.friend if hands.haul.friend != null \
			else main.thing if main != null else null
	if has != _has:
		_has = has
		_since = 0.0
	var lines := TripHeld.lines(_place, me, _since)
	if Net.voice.muted:                                  # (stays, so that nobody talks to himself for ten minutes)
		lines.append(UiKeyLine.make("Unmute", &"mute_mic"))
	hud.show_held(lines)


func _pause() -> void:
	var pause := PAUSE.instantiate() as PauseMenu
	pause.stops_game = Net.is_alone() and not Net.is_online()
	add_child(pause)
