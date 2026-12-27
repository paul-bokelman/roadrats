class_name TripHud
extends Node
## Tells the HUD what the run is like: gas, heat, cash, the next stop, who is in trouble, and what use would do to the thing he
## looks at. It asks nothing of anybody; Esc opens the pause menu.

const HUD := preload("res://ui/hud/hud.tscn")
const PAUSE := preload("res://ui/screens/pause_menu.tscn")

var hud: Hud

var _place: TripPlace
var _shown: Interactable = null
var _said := ""                      ## of himself
var _words := ""                     ## of what he looks at


func setup(place: TripPlace) -> void:
	_place = place
	hud = HUD.instantiate() as Hud
	add_child(hud)
	process_physics_priority = Traveller.PRIORITY + 2
	place.run.changed.connect(_show_run)
	place.run.person_changed.connect(func(_who: String) -> void: _show_crew())
	place.run.truck_changed.connect(_on_truck_changed)
	place.hands.changed.connect(_show_hands)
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


func _show_hands() -> void:
	hud.show_carried(TripHands.NAMES.get(_place.hands.item(_place.players.me()), ""), 0)


# --- What he looks at --------------------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	var me := _place.players.me() if _place != null else null
	if me == null or me.local == null:
		return
	var use: Interactable = null
	if me.seat == null and _place.uses.may(me):
		use = _place.uses.looked_at if _place.uses.looked_at != null else me.local.reach.usable()
	var throws := use == null and _place.load_.throws()
	var words := ("throw" if throws else "") if use == null else "%s %s" % [use.prompt, me.local.intent.reach_held]
	if use == _shown and words == _words:
		return
	_shown = use
	_words = words
	if throws:
		hud.name_thing(null)
		hud.show_prompt([UiKeyLine.make("Throw the meat", &"use")] as Array[UiKeyLine])
	elif use == null or use.prompt.is_empty():
		hud.hide_prompt()
		hud.name_thing(null)
	else:
		_show_prompt(use, me.local.intent.reach_held)

func _show_prompt(use: Interactable, hand_out: bool) -> void:
	var goods := _place.shops.goods_of(use)
	var lines: Array[UiKeyLine] = []
	if goods != null and goods.item != GoodsSpot.WATER:
		if hand_out:
			lines.append(UiKeyLine.make("Steal", &"use"))
		else:
			lines.append(UiKeyLine.make("Buy", &"use"))
			lines.append(UiKeyLine.make("Steal", &"reach", true))
		hud.name_thing(goods, String(goods.item).capitalize(), goods.price())
	else:
		hud.name_thing(null)
		lines.append(UiKeyLine.make(use.prompt, &"use"))
	hud.show_prompt(lines)


func _unhandled_key_input(event: InputEvent) -> void:
	if (event as InputEventKey).physical_keycode == KEY_ESCAPE and event.is_pressed() and not UiScreen.any_open():
		get_viewport().set_input_as_handled()
		var pause := PAUSE.instantiate() as PauseMenu
		pause.stops_game = Net.is_alone() and not Net.is_online()
		add_child(pause)
