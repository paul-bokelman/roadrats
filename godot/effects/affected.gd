class_name Affected
extends RefCounted
## One player and everything that ails him now. Effects keeps one for everybody, on every machine: it follows his record in
## the rules, lets the effects add up in Bends, and puts the sum on his sight and his body.

var player: Player
var effects: Array[Effect] = []
var view := Bends.View.new()
var body := Bends.Body.new()
var voice := Bends.Voice.new()

var _all: Effects
var _beer: BeerEffect = null
var _pill: Effect = null
var _pill_id := &""
var _own_size: PlayerTuning          ## his numbers when nothing ails him
var _size := 1.0


func _init(who: Player, all: Effects) -> void:
	player = who
	_all = all
	_own_size = who.tuning
	if who.local != null:
		EffectInput.put_in(self)


# --- What the rules say ----------------------------------------------------------------------------------------------------

func hear(person: RunPerson) -> void:
	_hear_beer(person)
	if person.pill == _pill_id:
		return
	_pill_id = person.pill
	if _pill != null:
		_pill.wanted = 0.0
		_pill = null
	var def := Content.find(&"pill", _pill_id) as PillDef if _pill_id != &"" else null
	if def == null:
		return
	_pill = _start(def.make(), 1.0, _all.now() - (person.pill_until - _all.tuning.pill_seconds))
	if player.is_mine:
		_all.say(def.words)


func _hear_beer(person: RunPerson) -> void:
	if person.beers > 0 and _beer == null:
		var since := _all.now() - (person.beer_until - _all.tuning.beer_seconds)
		_beer = _start(BeerEffect.new(), person.drunk(), since) as BeerEffect
	if _beer == null:
		return
	_beer.wanted = person.drunk()
	_beer.bottle_at = person.beer_until - _all.tuning.beer_seconds if person.beers >= _all.tuning.beers_most else INF


func _start(effect: Effect, wanted: float, since: float) -> Effect:
	effect.player = player
	effect.effects = _all
	effect.wanted = wanted
	effect.begin(maxf(since, 0.0))
	effects.append(effect)
	return effect


# --- Every picture -----------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	view.clear()
	body.clear()
	voice.clear()
	for effect: Effect in effects.duplicate():
		effect.step(delta)
		if effect.is_over():
			_drop(effect)
			continue
		effect.show(body)
		effect.speak(voice)
		if player.local != null:
			effect.see(view, delta)
	_resize()
	_bend_body()
	if player.local != null:
		_bend_view()


func _drop(effect: Effect) -> void:
	effect.end()
	effects.erase(effect)
	if effect == _beer:
		_beer = null


func forget() -> void:
	for effect: Effect in effects:
		effect.end()
	effects.clear()
	if is_instance_valid(player):
		player.tuning = _own_size
		body.clear()
		_bend_body()


## A small man's eyes, reach and shape are small too, on every machine: the host measures with them.
func _resize() -> void:
	if absf(body.size - _size) < 0.01 and (body.size != 1.0 or _size == 1.0):
		return
	_size = body.size
	if _size == 1.0:
		player.tuning = _own_size
	else:
		var his := _own_size.duplicate() as PlayerTuning
		his.height *= _size
		his.eye_height *= _size
		his.crouch_height *= _size
		his.crouch_eyes *= _size
		his.seat_eyes *= body.seated
		his.look_distance *= lerpf(1.0, _size, 0.5)
		player.tuning = his
	player.set_crouching(player.crouching)


func _bend_body() -> void:
	var look := player.look as PlayerFigure
	if look == null:
		return
	var figure := look.figure
	figure.size = body.size
	figure.treads = body.treads
	figure.lean = Vector2.ZERO if player.is_mine else body.lean        # (his own eyes look down along it)
	if body.taller != 0.0:
		figure.global_basis *= Basis.from_scale(Vector3(1.0 - body.taller * 0.5, 1.0 + body.taller, 1.0 - body.taller * 0.5))


func _bend_view() -> void:
	var much := Effect.TUNING.steady_sway if Effects.steady else 1.0
	var camera := player.local.view
	camera.global_basis = camera.global_basis * Basis.from_euler(view.turn * much)
	camera.global_position += camera.global_basis.x * view.aside * much
	_all.screen.show_bends(view.double * (Effect.TUNING.steady_double if Effects.steady else 1.0), view.turn.z * much, view.lids)
