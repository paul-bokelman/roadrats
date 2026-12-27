extends Node3D
## The tiger, its cage and people on a trailer, to look at: tools/film.sh /abs/out.mp4 res://tiger/viewer.tscn --show=angry
##   --show=calm restless angry breaks out pounce lure roofs loose stop    what happens (also keys 1 to 8, in that order)
##   --view=beside door above far player    from where: a player's eyes beside the cage, from the truck's open back, ...
##               eyes: of whoever stands at the cage's side
##   --drive    over the test track, so that the trailer sways     --truck=box    the one with a room and a roof
##   --cost     says at the end what the tiger costs

const SHOWS: Array[String] = ["calm", "restless", "angry", "breaks", "out", "pounce", "lure", "roofs", "loose", "stop"]
const HUNGERS := {"calm": 0.1, "restless": 0.5, "angry": 0.72, "breaks": 0.98}
const VIEWS := {
	"beside": [Vector3(2.35, 2.75, 0.9), Vector3(0.0, 1.75, -0.55)],
	"door": [Vector3(-0.35, 2.75, 3.0), Vector3(0.0, 1.75, -0.4)],
	"above": [Vector3(2.4, 5.6, 2.6), Vector3(0.0, 1.2, 0.9)],
	"top": [Vector3(0.9, 3.6, -0.8), Vector3(0.0, 1.3, -0.8)],
	"far": [Vector3(6.4, 3.2, 2.4), Vector3(0.0, 1.6, 1.5)],
	"rear": [Vector3(2.2, 2.9, -3.4), Vector3(0.0, 1.6, 0.4)],
}

var yard: TigerYard
var _show := "calm"
var _view := "beside"
var _cost := false
var _camera := Camera3D.new()
var _time := 0.0
var _spent: PackedFloat32Array = []


func _ready() -> void:
	var truck := "flat"
	var drives := false
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--show": _show = value
			"--view": _view = value
			"--truck": truck = value
			"--drive": drives = true
			"--cost": _cost = true
	yard = TigerYard.make(truck, 940.0 if drives else TigerYard.STANDS)
	add_child(yard)
	add_child(_camera)
	_camera.fov = 62.0
	_camera.near = 0.03
	_camera.make_current.call_deferred()
	yard.me.local.input.script_intent = PlayerIntent.new()
	yard.person(0.9, 0.95, yard.track.trailer)
	if drives:
		yard.track.drive(940.0)
	for door: RideDoor in yard.track.truck.doors:
		door.set_open.call_deferred(true)
	_play.call_deferred(_show)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := (event as InputEventKey).physical_keycode - KEY_1
	if event.is_pressed() and key >= 0 and key < SHOWS.size():
		_play(SHOWS[key])


func _play(what: String) -> void:
	_show = what
	var trailer := yard.track.trailer
	var truck := yard.track.truck
	yard.track.ride(yard.me, 0.0, -2.2, 0.0, truck)
	if HUNGERS.has(what):
		yard.make_hungry(HUNGERS[what] as float, what != "breaks")
		return
	match what:
		"out", "lure":
			yard.track.ride(yard.me, 0.25, 1.35, 0.0, trailer)      # (in the open: in the corner it would leap on him)
			yard.track.ride(yard.people[0], -0.7, -2.4, 0.0, truck)
			yard.make_hungry(0.75)
			yard.let_out()
			if what == "lure":
				await _wait(6.0)
				yard.throw_meat(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.9, -0.2)), trailer.velocity + trailer.global_basis * Vector3(0.0, 0.5, -0.8))
				await _until_in()
				yard.cage.handled.emit(&"door", yard.me, -1)
				await _wait(0.7)
				yard.cage.handled.emit(&"bolt", yard.me, -1)
		"pounce":
			yard.track.ride(yard.me, 0.0, 1.6, 0.0, trailer)
			yard.track.ride(yard.people[0], 0.0, 0.0, 0.0, truck)
			yard.make_hungry(0.75)
			yard.let_out()
			await _wait(1.0)
			yard.me.knock_down(12.0)
		"wall":
			yard.make_hungry(0.75)
			yard.let_out()
			yard.track.ride(yard.people[0], 0.4, 1.0, 0.0, truck)
			for i in 20:
				yard.me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(truck.deck.outline.end.x - 0.1, 2.4, -2.6)))
				await _wait(0.5)
				if yard.swiped.size() > 0:
					return
		"roofs":
			yard.track.ride(yard.me, 0.0, -1.5, 0.0, truck)
			yard.track.ride(yard.people[0], 0.4, -2.4, 0.0, truck)
			yard.make_hungry(0.75)
			yard.let_out()
		"stop":                                    # (loose, and the truck brakes as hard as it can)
			yard.make_hungry(0.3)
			yard.track.ride(yard.people[0], 0.6, -0.6, 0.0, truck)
			for i in 2:
				yard.cage.handled.emit(&"strap", yard.me, i)
			yard.track.place(1300.0, 18.0)
			var driver := yard.track.drive(1300.0)
			driver.top = 18.0
			await _wait(1.5)
			driver.stop_at = driver.gone
		"loose":
			yard.make_hungry(0.72)
			for i in 2:
				yard.cage.handled.emit(&"strap", yard.me, i)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


func _until_in() -> void:
	for i in 2400:
		if yard.tiger.inside and not yard.tiger.is_in_door():
			return
		await get_tree().physics_frame


func _process(delta: float) -> void:
	_time += delta
	if _view == "player":
		yard.me.local.view.make_current()
	elif _view == "eyes":
		var he := yard.people[0]
		he.look.visible = false
		_camera.fov = 75.0
		_camera.look_at_from_position(he.shown_transform() * Vector3(0.0, he.eye_height(), 0.0), yard.cage.shown_transform() * Vector3(0.0, 0.62, 0.25))
	else:
		var from := yard.track.trailer.shown_transform()
		var view := VIEWS[_view] as Array
		_camera.look_at_from_position(from * (view[0] as Vector3), from * (view[1] as Vector3))
	if _cost:
		_measure()


## What a picture costs with and without it: the tiger's own part of the script's time.
func _measure() -> void:
	var from := Time.get_ticks_usec()
	yard.tiger.look._time += 0.0
	yard.tiger._process(0.0)
	yard.cage._process(0.0)
	_spent.append((Time.get_ticks_usec() - from) / 1000.0)
	if _spent.size() == 600:
		_spent.sort()
		print("[cost] the tiger and its cage, drawn: %.3f ms a picture (%.3f in 95 of 100)" % [_spent[300], _spent[570]])
