extends Node
## The road events, to look at: the rig drives itself into one of them.
##   tools/film.sh /abs/out.mp4 res://events/events_film.tscn --seconds=20 --event=stampede|dust_devil|ravine
##     [--race: straight on, however fast] [--view=seat|bed|above|side|ground] [--top=12] [--before=230] [--wait=metres before it that the rig stops] [--from=seconds] [--seed=1]

var stage: EventsStage
var _args: Dictionary[String, String] = {}
var _camera := Camera3D.new()
var _view := "seat"
var _wait := -1.0
var _eye := Vector3.ZERO
var _racing: TruckControls = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var event := StringName(_args.get("event", "stampede"))
	stage = EventsStage.make(event, _number("before", 200.0), true, int(_number("seed", 1.0)))
	add_child(stage)
	_view = _args.get("view", "seat")
	_wait = _number("wait", -1.0)
	stage.me.hide()
	stage.go(_number("top", 14.0))
	var speed := _number("speed", _number("top", 14.0))
	stage.truck.set_off(stage.truck.global_basis.z * speed)
	stage.trailer.set_off(stage.truck.velocity)
	if _args.has("race"):
		stage.driver.queue_free()
		stage.driver = null
		_racing = TruckControls.new()
		stage.truck.script_controls = _racing
	for i in 4:
		stage.things.put_out(&"beer" if i != 2 else &"meat", Transform3D(Basis.IDENTITY, Vector3(-0.6 + i * 0.4, stage.truck.deck_height + 0.1, -1.2)), Vector3.ZERO, stage.truck)
	match event:
		&"stampede": stage.events.stampede.goes_on(int(_number("dice", 5.0)), _number("from", 0.0))
		&"dust_devil": stage.events.devil.goes_on(int(_number("dice", 4.0)), _number("from", 0.0))
	if _args.has("walker"):
		var walker := stage.me
		walker.show()
		stage.stand(walker, _args["walker"].to_float(), _number("beside", 1.0))
		walker.yaw += _number("turn", 0.0)
		walker.local.input.script_intent.move = Vector2(0.0, -1.0) if _args.has("walks") else Vector2.ZERO
		walker.local.input.script_intent.run = _args.get("walks", "") == "run"
	_camera.fov = _number("fov", 70.0)
	_camera.far = Desert.SIGHT
	_camera.near = 0.08
	add_child(_camera)
	_camera.make_current()
	_eye = _middle()


func _number(key: String, otherwise: float) -> float:
	return _args[key].to_float() if _args.has(key) else otherwise


func _middle() -> Vector3:
	return stage.desert.road.slot(stage.event).place.origin


func _process(delta: float) -> void:
	_camera.make_current()
	var rig := stage.truck.shown_transform()
	match _view:
		"seat":
			_camera.global_transform = rig * Transform3D(Basis(Vector3.UP, PI), Vector3(0.45, 2.02, 1.62))
		"bed":
			_camera.global_transform = rig * Transform3D(Basis(Vector3.UP, PI + 0.35) * Basis(Vector3.RIGHT, -0.05), Vector3(0.5, stage.truck.deck_height + 1.5, -2.6))
		"back":
			_camera.global_transform = rig * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.3, stage.truck.deck_height + 1.6, -0.2))
		"above":
			_eye = _eye.lerp(rig.origin, 1.0 - exp(-delta * 3.0)) if _eye != _middle() else rig.origin
			var ahead := Vector3(rig.basis.z.x, 0.0, rig.basis.z.z).normalized()
			_camera.look_at_from_position(_eye - ahead * 17.0 + Vector3.UP * 13.0 + ahead.cross(Vector3.UP) * 6.0, _eye + ahead * 9.0)
		"side":
			var place := stage.desert.road.slot(stage.event).place
			var out := _number("out", 24.0)
			var at := place.origin + place.basis.x * out + place.basis.z * _number("back", 10.0)
			at.y = maxf(at.y, stage.desert.height(at.x, at.z)) + _number("up", 3.0)
			_camera.look_at_from_position(at, rig.origin.lerp(place.origin, _number("mid", 0.4)) + Vector3.UP)
		"walker":
			var me := stage.me
			_camera.global_transform = Transform3D(Basis(Vector3.UP, me.yaw), me.global_position + Vector3.UP * 1.42)


func _physics_process(_delta: float) -> void:
	if _racing != null:
		_racing.go = clampf(_number("top", 14.0) - stage.truck.forward_speed(), -1.0, 1.0)
		return
	if _wait >= 0.0:
		var along := stage.desert.road.nearest(stage.truck.global_position) - stage.desert.road.slot(stage.event).metres
		if along > -_wait - 25.0:
			stage.driver.top = maxf(0.0, (-_wait - along) * 0.5)
