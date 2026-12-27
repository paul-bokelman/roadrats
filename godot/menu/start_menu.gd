class_name StartMenu
extends Node3D
## The start of a run as a menu: the crew sits on the parked rig at Scenic View, and the run waits. The host's Play starts it for
## everybody: they get up, and everybody's view swings down into his own eyes. It is part of the run's place, so nothing loads.

const SCREEN := preload("res://ui/screens/start_screen.tscn")

var tuning := MenuTuning.standard()
var crew := MenuCrew.new()
var camera := MenuCamera.new()
var screen: StartScreen = null            ## null once the run has begun

var _place: TripPlace
var _air: DesertAir


func setup(place: TripPlace) -> void:
	_place = place
	_air = place.get_node("Air") as DesertAir
	_air.evening = tuning.evening
	add_child(crew)
	crew.setup(place.truck, place.players, tuning)
	add_child(camera)
	camera.setup(place.truck, tuning)
	_show_players(false)
	Net.player_joined.connect(_on_joined)
	Net.player_left.connect(func(who: NetPlayer) -> void: crew.remove(who.id))
	screen = SCREEN.instantiate() as StartScreen
	add_child(screen)
	screen.play.connect(Net.ask_host.bind(self, &"ask_begin"))
	place.hud.hud.hide()


## Host: only he starts the run.
func ask_begin() -> void:
	if Net.asking != Net.HOST or screen == null or not screen.is_waiting():
		return
	Net.remember(&"menu", false)
	for id: int in _place.players.of_id:
		var player := _place.players.of_id[id]
		var feet := tuning.stands[player.slot]
		var heading := deg_to_rad(tuning.turned[player.slot])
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
	crew.stand_up(tuning.gets_up)
	camera.into(_place.players.me().local.view)
	camera.arrived.connect(_on_arrived)
	create_tween().tween_property(_air, ^"evening", 0.0, tuning.day_comes).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(tuning.gets_up, false, true).timeout
	_show_players(true)
	crew.queue_free()


func _on_arrived() -> void:
	screen.queue_free()
	screen = null
	_place.players.me().local.view.make_current()
	camera.queue_free()
	_place.hud.hud.show()


func _on_joined(who: NetPlayer) -> void:
	if screen != null and screen.is_waiting():
		crew.add(who.id)
		_show_players(false)


func _show_players(on: bool) -> void:
	for id: int in _place.players.of_id:
		_place.players.of_id[id].look.visible = on
