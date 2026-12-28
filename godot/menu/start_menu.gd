class_name StartMenu
extends Node3D
## The start of a run as a menu: the crew sits on the parked rig at Scenic View, and the run waits. The host's Play starts it for
## everybody: they get up, and everybody's view swings down into his own eyes. It is part of the run's place, so nothing loads.

signal begun                             ## on every machine: Play was pressed

const SCREEN := preload("res://ui/screens/start_screen.tscn")
const INVITE := preload("res://ui/screens/invite_screen.tscn")

var tuning := MenuTuning.standard()
var crew := MenuCrew.new()
var camera := MenuCamera.new()
var screen: StartScreen = null            ## null once the run has begun
var board := UiWorldSign.new()            ## the name and the choices, painted; it stays where it stands when the run begins

var wardrobe: Wardrobe

var _place: TripPlace
var _air: DesertAir


## On every machine, once the run's place stands. It is called "Menu" on all of them: the host tells it when to begin.
static func open(place: TripPlace, clothes: Wardrobe) -> StartMenu:
	var menu := StartMenu.new()
	menu.name = "Menu"
	place.add_child(menu)
	menu.setup(place, clothes)
	return menu


func setup(place: TripPlace, clothes: Wardrobe) -> void:
	_place = place
	wardrobe = clothes
	_air = place.get_node("Air") as DesertAir
	_bend_the_rig()
	_light(1.0)
	place.run.changed.connect(_keep_the_light)
	add_child(crew)
	crew.setup(place.truck, place.players, tuning)
	add_child(camera)
	camera.setup(place.truck, tuning)
	_show_players(false)
	Net.player_joined.connect(_on_joined)
	Net.player_left.connect(_on_left)
	screen = SCREEN.instantiate() as StartScreen
	add_child(screen)
	add_child(board)
	_stand_the_sign()
	screen.paint_on(board)
	board.arrive()
	screen.play.connect(Net.ask_host.bind(self, &"ask_begin"))
	screen.dresses.connect(_dress)
	screen.invites.connect(_invite)
	place.hud.hud.hide()
	if Net.is_host():
		place.music.radio.play_quietly.call_deferred()      # (once: it tells whoever comes later by itself)


## Beside the rig, on the ground, turned to the first view.
func _stand_the_sign() -> void:
	var frame := _place.truck.global_transform
	var foot := frame * tuning.sign_at
	foot.y = _place.desert.height(foot.x, foot.z)
	var faces := frame * tuning.from - foot
	faces.y = 0.0
	board.global_transform = Transform3D(Basis.looking_at(-faces.normalized()).rotated(Vector3.UP, deg_to_rad(tuning.sign_turned)), foot)


## Host: only he starts the run.
func ask_begin() -> void:
	if Net.asking != Net.HOST or screen == null or not screen.is_waiting():
		return
	Net.remember(&"menu", false)
	for id: int in _place.players.of_id:
		var player := _place.players.of_id[id]
		var feet := tuning.stands[player.slot]
		var heading := deg_to_rad(tuning.looks[player.slot])
		if feet.y > 0.5:
			player.move_to(_place.truck, feet, heading)
		else:
			var there := _place.truck.global_transform
			player.move_to(null, there * feet, heading + there.basis.get_euler().y)
	Net.tell_all(self, &"begin")


## Everywhere.
func begin() -> void:
	if screen == null or not screen.is_waiting():
		return
	screen.leave_off()
	begun.emit()
	crew.stand_up(tuning.gets_up)
	_place.players.me().pitch = -tuning.looks_down
	camera.into(_place.players.me().local.view)
	camera.arrived.connect(_on_arrived)
	create_tween().tween_method(_light, 1.0, 0.0, tuning.day_comes).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(tuning.gets_up, false, true).timeout
	_show_players(true)
	crew.queue_free()


## The trailer stands at an angle, so that both the cab and the cargo are seen from their side. On every machine alike.
func _bend_the_rig() -> void:
	var truck := _place.truck
	var trailer := _place.trailer
	var bend := Basis(Vector3.UP, deg_to_rad(tuning.trailer_turned))
	trailer.put_at(truck.global_transform * Transform3D(bend, truck.hitch.position - bend * trailer.eye.position))


## share 1: the menu's own light, the same on the rig whichever way its road goes. 0: the run's.
func _light(share: float) -> void:
	_air.evening = tuning.evening * share
	var wanted := _place.truck.global_basis.get_euler().y + deg_to_rad(tuning.sun_turned)
	_air.rotation.y = wrapf(wanted - _air.sun.rotation.y, -PI, PI) * share


## The run's clock shows the run's day in the air whenever the run changes: until Play, the menu's own light stays.
func _keep_the_light() -> void:
	if is_instance_valid(screen) and screen.is_waiting():
		_light(1.0)


func _on_arrived() -> void:
	screen.queue_free()
	screen = null
	_place.players.me().local.view.make_current()
	camera.queue_free()
	_place.hud.hud.show()


## The game opens to friends with the first look at who could come. They come in here, onto the truck.
func _invite() -> void:
	App.open_to_friends()
	screen.push(INVITE)


## Close to him, and what he picks is on him at once.
func _dress(outfits: OutfitScreen) -> void:
	var offer := func() -> void: outfits.offer(_place.players.me().outfit, wardrobe.taken())
	offer.call()
	wardrobe.changed.connect(offer)
	outfits.picked.connect(wardrobe.choose)
	outfits.tree_exiting.connect(func() -> void: wardrobe.changed.disconnect(offer))
	outfits.closed.connect(camera.show_all)
	outfits.tree_exiting.connect(crew.show_only.bind(0))
	crew.show_only(Net.my_id())
	camera.show_one(crew.place_of(Net.my_id()), crew.cushion_of(Net.my_id()))


func _on_joined(who: NetPlayer) -> void:
	if screen != null and screen.is_waiting():
		crew.add(who.id)
		_show_players(false)


func _on_left(who: NetPlayer) -> void:
	if is_instance_valid(crew):                 # (the run has begun: nobody sits there any more)
		crew.remove(who.id)


func _show_players(on: bool) -> void:
	for id: int in _place.players.of_id:
		_place.players.of_id[id].look.visible = on
