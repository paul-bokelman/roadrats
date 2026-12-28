class_name Game
extends Node
## The session, and going from place to place together. The run itself is a place: game/trip/. The start
## menu is the same place before the run begins (menu/).
## Only the host decides; every machine builds the places it is told to go to.

## id: its scene.
const PLACES: Dictionary[StringName, String] = {
	&"empty_place": "res://game/empty_place.tscn",
	&"trip": "res://game/trip/trip_place.tscn",
}
const FIRST := &"trip"
const SEEDS := 100000                     ## short enough to say to a friend
const COVER := preload("res://ui/hud/loading_cover.tscn")

var here: Node3D                          ## the place that is built; null: none
var opens_menu := false                   ## menu: what is built now begins as the start menu (TripJoins asks)
var next_seed := -1                       ## tests and --seed=7: this one instead of any

var _cover: LoadingCover
var _untold := ""                         ## said once something is there to say it on


func setup() -> void:
	add_child(FriendList.new())
	_cover = COVER.instantiate() as LoadingCover
	add_child(_cover)
	_cover.hide()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			next_seed = arg.get_slice("=", 1).to_int()
	Net.place_requested.connect(_on_place_requested)
	Net.session_started.connect(_on_session_started)
	Net.session_failed.connect(_on_session_failed)
	Net.session_ended.connect(to_menu)
	Net.progress.connect(_tell)
	Net.player_joined.connect(func(who: NetPlayer) -> void: _tell("%s is here." % UiText.short(who.name)))
	Net.player_left.connect(func(who: NetPlayer) -> void: _tell("%s left." % UiText.short(who.name)))
	Net.player_refused.connect(func(who: String, _reason: String) -> void: _tell("%s tried to join and couldn't." % UiText.short(who)))
	Net.join_requested.connect(join)
	Net.invited.connect(func(by: String, _target: String) -> void: _tell("%s invites you." % UiText.short(by)))


# --- Starting and stopping ---

func play_solo() -> void:
	_leave()
	go(FIRST)


## Host: everybody back to the start, with another road.
func drive_again() -> void:
	if Net.is_host():
		go(FIRST)


## menu: with Steam if it runs, or by address.
func open_to_friends() -> void:
	if Net.state == NetSession.State.SOLO:
		Net.host(may_use_steam())


func join(target: String) -> void:
	_leave()
	Net.join(target)


## menu: alone in the first place, which waits with the start menu.
func to_menu(why := "") -> void:
	_leave()
	go(FIRST, true, true)
	if not why.is_empty():
		_tell(why)


## Not for whoever plays nothing: tests and pictures.
static func may_use_steam() -> bool:
	return DisplayServer.get_name() != "headless" and Net.start_steam().is_empty()


func _leave() -> void:
	_drop_place()
	if Net.state != NetSession.State.SOLO or not Net.place.is_empty():
		Net.leave()


func _on_session_started() -> void:
	if Net.is_host() and here == null:    # (whoever joins is told where to go; menu: who is somewhere already stays there)
		go(FIRST)


## menu: his game couldn't be opened to friends: it goes on. He couldn't get into another: back to the menu.
func _on_session_failed(why: String) -> void:
	if here != null and not Net.place.is_empty():
		_tell(why)
	else:
		to_menu(why)


## On the screen that is open, or on the HUD. Without either, in the log.
func _tell(text: String) -> void:
	if UiScreen.any_open():
		get_tree().call_group(UiScreen.SCREENS, &"say_on_top", text)
	elif here is TripPlace and here.is_node_ready():
		(here as TripPlace).hud.say(text)
	elif here == null and not Net.place.is_empty():
		_untold = text
	else:
		print(text)


# --- Going somewhere ---

## Host: everybody goes there. joinable: friends may still come in there. with_menu: the start menu first.
func go(id: StringName, joinable := true, with_menu := false) -> void:
	Net.go_to(id, {"seed": next_seed if next_seed >= 0 else randi() % SEEDS, "menu": with_menu}, joinable)


func _on_place_requested(id: StringName, data: Dictionary) -> void:
	_drop_place()
	var number := Net.place_number
	if DisplayServer.get_name() != "headless":
		_cover.cover("The desert is being laid out")
		await RenderingServer.frame_post_draw          # (it is seen before the building stops everything)
		if number != Net.place_number or Net.place != id:
			return
	if not PLACES.has(id):
		push_error("Game: there is no place called '%s'" % id)
		return
	here = (load(PLACES[id]) as PackedScene).instantiate() as Node3D
	here.name = "Place"                   # (its path is the same on every machine)
	if here is TripPlace:
		(here as TripPlace).the_seed = data.get("seed", 1) as int
	opens_menu = data.get("menu", false) as bool
	add_child(here)
	App.place = id
	Net.place_ready()
	_cover.lift()
	if not _untold.is_empty():
		_tell(_untold)
		_untold = ""


func _drop_place() -> void:
	App.place = App.MENU
	if here != null:
		remove_child(here)
		here.queue_free()
		here = null
