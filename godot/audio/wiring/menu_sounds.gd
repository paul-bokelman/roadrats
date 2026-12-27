class_name MenuSounds
extends SoundPart
## Before the run and after it. The start menu is a quiet morning beside the parked truck, whose metal still ticks; on Play a
## door shuts and it starts. At the end the snapshot falls onto the board. (The notes for how it went: RunSounds.)

const BIRDS: Array[StringName] = [&"bird_raven", &"bird_hawk"]
const SETTLES := 1.5                       ## seconds: until then everybody is only given what he wore last time

var _truck: TruckSounds
var _menu: StartMenu = null
var _waits := false
var _waited := 0.0
var _bird_in := 4.0
var _sign_in := 2.0
var _sign: Node3D = null


func setup(truck: TruckSounds, ending: Node, start: StopSounds) -> void:
	_sign = start.sign_here
	_truck = truck
	ending.child_entered_tree.connect(func(what: Node) -> void:
		if what is RunEnd:
			_follow_end.call_deferred(what as RunEnd))


## The menu has just joined the place: it still has to set itself up.
func follow(menu: StartMenu) -> void:
	_menu = menu
	_waits = true
	_truck.rest(true)


func look(delta: float) -> void:
	if not _waits:
		return
	if not is_instance_valid(_menu) or _menu.is_node_ready() and _waited > 0.0 and (_menu.screen == null or not _menu.screen.is_waiting()):
		_waits = false
		Audio.play(&"truck_door_close", _truck.at_engine())
		after(T.starts_after, _truck.rest.bind(false))
		return
	if _waited == 0.0:
		_menu.wardrobe.changed.connect(_on_dressed)
	_waited += delta
	_bird_in -= delta
	if _bird_in < 0.0:
		_bird_in = any(T.menu_birds)
		Audio.play(BIRDS.pick_random() as StringName, null, 0.7)
	_sign_in -= delta
	if _sign_in < 0.0 and _sign != null:
		_sign_in = any(T.menu_signs)
		Audio.play(&"sign_squeak", near_ears(_sign.global_position + Vector3.UP * 3.0), 0.7)


func _on_dressed() -> void:
	if _waits and _waited > SETTLES:
		Audio.play(&"outfit_change")


func _follow_end(end: RunEnd) -> void:
	end.results.get_node(^"Root").child_entered_tree.connect(func(what: Node) -> void:
		if what is Snapshot:
			after(Snapshot.LATE + Snapshot.FALLS * 0.5, func() -> void: Audio.play(&"photo_land")))
