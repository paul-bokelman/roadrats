extends Node
## The road events, to look at: the rig drives itself into one of them.
##   tools/film.sh /abs/out.mp4 res://events/events_film.tscn --seconds=20 --event=stampede|dust_devil|ravine
##     [--race: straight on, however fast] [--view=seat|bed|back|above|side] [--top=12] [--before=230] [--wait=metres before it that the rig stops] [--from=seconds] [--seed=1] [--meet=seconds: somebody the dust devil lifts] [--day=0.6: golden hour; 0 midday to 1 night] [--gust: tumbleweeds blow across the road at once] [--plume: somebody drives by on the far side at once]

var stage: EventsStage
var _args: Dictionary[String, String] = {}
var _camera := Camera3D.new()
var _view := "seat"
var _wait := -1.0
var _eye := Vector3.ZERO
var _costs := Vector4.ZERO
var _frames := 0
var _since := 0.0
var _worst := 0.0
var _racing: TruckControls = null
var _eyes: Player = null                    ## whose the film's are, aboard


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var event := StringName(_args.get("event", "stampede"))
	stage = EventsStage.make(event, _number("before", 200.0), true, int(_number("seed", 1.0)))
	stage.day = _number("day", 0.0)
	add_child(stage)
	_view = _args.get("view", "seat")
	_wait = _number("wait", -1.0)
	_eyes = stage.me
	if _is_aboard():
		_man_the_rig()
	else:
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
		stage.things.put_out(&"beer" if i != 2 else &"water_jug", Transform3D(Basis.IDENTITY, Vector3(-0.6 + i * 0.4, stage.truck.deck_height + 0.1, -1.2)), Vector3.ZERO, stage.truck)
	match event:
		&"stampede" when not _args.has("nothing"): stage.events.stampede.goes_on(int(_number("dice", 5.0)), _number("from", 0.0))
		&"dust_devil": stage.events.devil.goes_on(int(_number("dice", 4.0)), _number("from", 0.0))
	if _args.has("walker"):
		var walker := stage.me
		walker.show()
		stage.stand(walker, _args["walker"].to_float(), _number("beside", 1.0))
		walker.yaw += _number("turn", 0.0)
		walker.local.input.script_intent.move = Vector2(0.0, -1.0) if _args.has("walks") else Vector2.ZERO
		walker.local.input.script_intent.run = _args.get("walks", "") == "run"
	if _args.has("meet"):                     # (he stands where the dust devil will be then)
		stage.me.show()
		var there := stage.events.devil.where(_number("meet", 14.0))
		stage.desert.prepare_solid(there)
		there.y = stage.desert.height(there.x, there.z) + 0.05
		stage.me.put_at(Transform3D(Basis.IDENTITY, there))
	if _args.has("gust"):
		(stage.events.get_node(^"Tumbleweeds") as Tumbleweeds).gust.call_deferred()
	if _args.has("plume"):
		(stage.events.get_node(^"FarPlume") as FarPlume).pass_by.call_deferred()
	if _args.has("measure"):
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_camera.fov = _number("fov", 70.0)
	_camera.far = Desert.SIGHT
	_camera.near = 0.08
	add_child(_camera)
	_camera.make_current()
	_eye = _middle()


func _number(key: String, otherwise: float) -> float:
	return _args[key].to_float() if _args.has(key) else otherwise


func _is_aboard() -> bool:
	return not (_args.has("walker") or _args.has("meet") or _args.has("measure"))


## Four of them: at the wheel, beside him, and two in the bed. The film's eyes are those of the one it is about.
func _man_the_rig() -> void:
	var others: Array[Player] = [stage.person(1), stage.person(2), stage.person(3)]
	var in_bed := others[1]
	_eyes = in_bed if _view in ["bed", "back"] else stage.me
	_eyes.local.view.far = Desert.SIGHT
	for each: Player in others + ([stage.me] as Array[Player]):
		if each != _eyes:
			(each.look as PlayerFigure).figure.set_own(false)      # (seen by somebody else: with a head)
	stage.truck.seats.sit(0, stage.me)      # (this machine's own player drives, whoever looks: so the rig is its own, and what hits it pushes it)
	stage.truck.seats.sit(1, others[0])
	stage.ride(in_bed, 0.45, -2.4, stage.truck)
	stage.ride(others[2], -0.85, -0.6 if _view != "back" else -3.3, stage.truck)       # (out of the way of the one who looks)
	in_bed.yaw = 0.0 if _view == "back" else PI + 0.3
	others[2].yaw = PI - 0.5
	others[0].yaw = PI - 0.15


func _middle() -> Vector3:
	return stage.desert.road.slot(stage.event).place.origin


func _process(delta: float) -> void:
	_camera.make_current()
	if _args.has("measure"):
		_measure(delta)
	var rig := stage.truck.shown_transform()
	match _view:
		"seat", "bed", "back":
			_eyes.local.view.make_current()
		"above":
			_eye = _eye.lerp(rig.origin, 1.0 - exp(-delta * 3.0)) if _eye != _middle() else rig.origin
			var ahead := Vector3(rig.basis.z.x, 0.0, rig.basis.z.z).normalized()
			_camera.look_at_from_position(_eye - ahead * 17.0 + Vector3.UP * 13.0 + ahead.cross(Vector3.UP) * 6.0, _eye + ahead * 9.0)
		"side":
			var place := stage.desert.road.slot(stage.event).place
			var out := _number("out", 24.0)
			var at := place.origin + place.basis.x * out + place.basis.z * _number("back", 10.0)
			at.y = maxf(at.y, stage.desert.height(at.x, at.z)) + _number("up", 3.0)
			if _args.has("meet"):
				_eye = _eye.lerp(stage.me.global_position, 1.0 - exp(-delta * 4.0)) if _eye.distance_to(stage.me.global_position) < 30.0 else stage.me.global_position
				_camera.look_at_from_position(_eye * Vector3(1, 0, 1) + Vector3.UP * (stage.events.devil.centre.y + 3.0) + place.basis.x * out, _eye + Vector3.UP * 1.5)
				return
			_camera.look_at_from_position(at, rig.origin.lerp(place.origin, _number("mid", 0.4)) + Vector3.UP)
		"walker":
			var me := stage.me
			_camera.global_transform = Transform3D(Basis(Vector3.UP, me.yaw), me.global_position + Vector3.UP * 1.42)


## What a second costs: --measure (--nothing: without the herd, to compare), with tools/godot.sh and a window (no film).
func _measure(delta: float) -> void:
	var view := get_viewport().get_viewport_rid()
	_costs += Vector4(RenderingServer.viewport_get_measured_render_time_gpu(view), RenderingServer.viewport_get_measured_render_time_cpu(view),
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_frames += 1
	_worst = maxf(_worst, delta * 1000.0)
	_since += delta
	if _since < 2.0:
		return
	var one := _costs / _frames
	print("[measured] %s %.0f s: gpu %.1f ms, drawing %.1f, a physics step %.2f, scripts %.2f; %.0f frames a second, the worst %.0f ms; %d draws, %.2f million triangles" % [
			_args.get("event", ""), stage.events.stampede.seconds if stage.event == &"stampede" else stage.events.devil.seconds, one.x, one.y, one.z, one.w,
			_frames / _since, _worst, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	_costs = Vector4.ZERO
	_frames = 0
	_since = 0.0
	_worst = 0.0


func _physics_process(_delta: float) -> void:
	if _racing != null:
		_racing.go = clampf(_number("top", 14.0) - stage.truck.forward_speed(), -1.0, 1.0)
		return
	if _wait >= 0.0:
		var along := stage.desert.road.nearest(stage.truck.global_position) - stage.desert.road.slot(stage.event).metres
		if along > -_wait - 25.0:
			stage.driver.top = maxf(0.0, (-_wait - along) * 0.5)
