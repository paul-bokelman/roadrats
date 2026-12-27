class_name TripHud
extends Node
## Tells the HUD what the run is like: gas, heat, cash, the next stop, who is in trouble, and what use would do to the thing he
## looks at. It asks nothing of anybody; Esc opens the pause menu.

const HUD := preload("res://ui/hud/hud.tscn")
const LOOKS_EVERY := 6               ## steps
const PAUSE := preload("res://ui/screens/pause_menu.tscn")

var hud: Hud

var _place: TripPlace
var _look: TripPrompt
var _steps := 0
var _shown := ""                     ## of what he looks at
var _holds := ""
var _said := ""                      ## of himself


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
	Net.player_left.connect(func(member: NetPlayer) -> void: hud.remove_member(member.id))
	Net.voice.talking_changed.connect(hud.set_talking)
	_show_run()
	_show_crew()


## For everybody on this machine.
func say(words: String) -> void:
	hud.say(words)


## Host: only for him.
func tell(player: Player, words: String) -> void:
	Net.tell(player.authority, self, &"say", [words])


func _show_run() -> void:
	var run := _place.run
	var next := run.route.buyer()
	for stop: RunRoute.Place in run.route.stops:
		if stop.metres > run.truck.metres + RunTuning.standard().stop_reach:
			next = stop
			break
	hud.show_trip(run.truck.gas / RunTuning.standard().tank, run.truck.heat, run.truck.is_steaming(), run.cash,
			next.title, maxf(next.metres - run.truck.metres, 0.0))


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
		if member.id != Net.my_id():
			hud.set_member(member.id, member.name, words)
		elif words != _said:
			_said = words
			if words == "Dead":
				hud.say("You are dead until the next stop.")
			elif words == "Left behind":
				hud.say("They left without you.")


func _on_truck_changed() -> void:
	var truck := _place.run.truck
	if truck.is_empty():
		hud.say("Out of gas. Push!")
	elif truck.boiled:
		hud.say("The engine boils. It needs water, or time.")


# --- What he looks at, and holds ----------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var me := _place.players.me() if _place != null else null
	if me == null or me.local == null:
		return
	if me.local.intent.pause and not UiScreen.any_open():
		_pause()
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


func _pause() -> void:
	var pause := PAUSE.instantiate() as PauseMenu
	pause.stops_game = Net.is_alone() and not Net.is_online()
	add_child(pause)
