class_name EffectsRunFilm
extends Node
## A pill on the moving truck in a real run, through the eyes of the friend who rides in the bed with him.
##   tools/film.sh /abs/out.mp4 res://effects/run_film.tscn --do=small|float|places --seconds=14 [--seed=1]

const ALONG := 250.0                ## metres down the road
const TAKEN_AT := 2.0

var place: TripPlace
var me: Player
var him: Player

var _do := EffectsLab._option("do", "small")
var _driver := RoadDriver.new()
var _time := 0.0
var _taken := false
var _swapped := INF


func _ready() -> void:
	App.begin()
	App.game.next_seed = EffectsLab._option("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = PlayerIntent.new()
	place.run.join("1")
	him = Player.create(1)                       # (ours, so that he can be put somewhere)
	him.name = "Him"
	place.players.add_child(him)
	place.players.of_id[2] = him
	him.local.input.script_intent = PlayerIntent.new()
	(him.look as PlayerFigure).figure.set_own(false)
	place.run.eat("1")
	place.put_rig(ALONG)
	add_child(_driver)
	_driver.setup(place.truck, place.trailer, place.way.road, place.way.road.slot(&"start").metres + ALONG)
	_driver.top = 14.0
	var deck := place.truck.deck_height + 0.02
	me.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(-0.35, deck, -1.45)))
	him.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(0.2, deck, -3.3)))
	him.yaw = PI
	me.yaw = 0.0
	me.local.view.make_current()
	var effects := place.find_child("Effects", false, false) as Effects
	(effects.screen.get_child(0) as CanvasItem).hide()      # (his sight, not mine)
	effects.says = Callable()                # (his words)
	var only_him := Players.new()            # (so that it is the tiger he changes places with, not me)
	only_him.of_id = {2: him}
	effects._players = only_him
	effects._hear()
	effects.changed_places.connect(func(_who: Player, _with: Node3D) -> void: _swapped = _time)


func _physics_process(delta: float) -> void:
	if him == null:
		return
	_time += delta
	if not _taken and _time > TAKEN_AT:
		_taken = true
		var tuning := place.run._tuning.duplicate() as RunTuning
		tuning.pills.assign([StringName(_do)])
		place.run.person("1")._tuning = tuning
		place.run.swallow_pill("1")


func _process(delta: float) -> void:
	if him == null or _driver.get_parent() == null:
		return
	if him.local.view.current:                # (it took over when he was made)
		me.local.view.make_current()
	var at := him.shown_transform().origin + Vector3.UP * him.body_height() * 0.6
	if _time - _swapped < 3.0 and place.tiger != null:       # (what stands there now; then he looks for his friend)
		at = place.tiger.global_position + Vector3.UP * 0.6
	var to := place.truck.shown_transform().basis.orthonormalized().inverse() * (at - me.local.view.global_position)      # (he looks round from the truck's nose)
	var much := 1.0 - exp(-6.0 * delta)
	me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.z), much)
	me.pitch = lerpf(me.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.3), much)
