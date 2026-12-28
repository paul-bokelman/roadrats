class_name TripHud
extends Node
## Tells the HUD what the run is like: gas, cash, where to, who is in trouble, and what the buttons do to the thing he
## looks at (TripPrompt) and with what he holds (TripHeld). It asks nothing of anybody; Esc opens the pause menu.

const HUD := preload("res://ui/hud/hud.tscn")
const LOOKS_EVERY := 6               ## steps
const PAUSE := preload("res://ui/screens/pause_menu.tscn")
const TEACH_NEAR := 7.0              ## metres from the truck: "get in" is taught there, the first time
const TEACH_AFTER := 4.0             ## seconds after the greeting: the sky is being lettered
const TEACH_LOOSE := 0.5             ## a rope that loose teaches the ropes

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
var _sat := 0                        ## times he has sat down
var _was_empty := false
var _teaches := false                ## getting in can be taught: the sky has been lettered, he has not been told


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
	place.run.ended.connect(_on_ended)
	place.run.statue_changed.connect(_show_run)
	_show_run()
	_show_crew()
	place.truck.coughed.connect(func() -> void: hud.teach(&"dry", "Nearly dry. Pour in the can from the bed"))
	var lashing := Lashing.of(place.cargo)
	if lashing != null:
		lashing.worked.connect(_on_rope_worked)
	hud.visibility_changed.connect(_greet)               # (the start menu hides it until he is on his feet)
	_greet.call_deferred()


## What this is about, once, lettered across the sky, to whoever is there from the start. After that the game says it.
func _greet() -> void:
	if not is_inside_tree():                             # (asked for later, and the place is gone meanwhile)
		return
	if not _greeted and hud.visible and _place.run.stage == Run.Stage.START:
		_greeted = true
		hud.show_title("Deliver him before dark", "one marble statue, for the buyer")
		get_tree().create_timer(TEACH_AFTER, false).timeout.connect(_may_teach)


func _may_teach() -> void:
	_teaches = true


## The three things that are taught, each once, at the moment it matters (Hud.teach): getting in, here; the ropes and the
## gas by their own signals.
func _teach_getting_in(me: Player) -> void:
	if _teaches and me.seat == null and hud.visible and me.global_position.distance_to(_place.truck.global_position) < TEACH_NEAR:
		_teaches = false
		hud.teach(&"get_in", "Get in and drive", &"use")


func _on_rope_worked(_rope: int, looseness: float) -> void:
	if looseness >= TEACH_LOOSE:
		hud.teach(&"ropes", "The ropes are working loose. Stop and pull them tight")


## The few big moments of a run: a stop reached, night, the delivery.
func title(words: String, under := "") -> void:
	hud.show_title(words, under)


func _on_ended(ending: RunEnding) -> void:
	if ending.is_delivered():
		title("Delivered")
	elif ending.loss == RunEnding.Loss.NIGHT:
		title("Night has fallen", "the buyer has left")
	elif ending.loss == RunEnding.Loss.STATUE_LOST:
		title("Gone for good", "nothing to deliver")


## For everybody on this machine.
func say(words: String) -> void:
	hud.say(words)


## Host: only for him.
func tell(player: Player, words: String) -> void:
	Net.tell(player.authority, self, &"say", [words])


func _show_run() -> void:
	var run := _place.run
	var way := _where_to(run)
	hud.show_trip(run.truck.gas / RunTuning.standard().tank, 0.0, false, run.cash, way[0] as String, way[1] as float)


## Where to, in words, and how far. A statue that lies on the road comes before any stop: nothing is delivered without it.
static func _where_to(run: Run) -> Array:
	var reach := RunTuning.standard().stop_reach
	var buyer := run.route.buyer()
	if not run.statue.aboard and not run.statue.lost:
		return ["Go back for the statue", absf(run.truck.metres - run.statue.at)]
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
	if truck.is_empty() and not _was_empty:
		hud.say("Out of gas. Bring a can, or push!")
	_was_empty = truck.is_empty()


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
	_teach_getting_in(me)
	if _look.says() != _shown:
		_shown = _look.says()
		hud.name_thing(_look.names, _look.title, _look.worth)
		if _look.lines.is_empty():
			hud.hide_prompt()
		else:
			hud.show_prompt(_look.lines)
	var main := Hands.of(me).main()
	var holds := main.thing.title() if main != null else ""
	if holds != _holds:
		_holds = holds
		hud.show_carried(holds, 0)
	var hands := Hands.of(me)
	var has: Object = me.seat if me.seat != null else hands.heavy.thing if hands.heavy.thing != null else hands.haul.friend if hands.haul.friend != null \
			else main.thing if main != null else null
	if has != _has:
		_has = has
		_since = 0.0
		_sat += int(me.seat != null and has == me.seat)
	var lines := TripHeld.lines(_place, me, _since, _sat)
	if Net.voice.muted:                                  # (stays, so that nobody talks to himself for ten minutes)
		lines.append(UiKeyLine.make("Unmute", &"mute_mic"))
	hud.show_held(lines)


func _pause() -> void:
	var pause := PAUSE.instantiate() as PauseMenu
	pause.stops_game = Net.is_alone() and not Net.is_online()
	add_child(pause)
