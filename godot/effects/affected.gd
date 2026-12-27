class_name Affected
extends RefCounted
## One player and everything that ails him now. Effects keeps one for everybody, on every machine: it follows his record in
## the rules, lets the effects add up in Bends, and puts the sum on his sight and his body.

const FRESH := 2.0                  ## seconds: whoever comes later than that doesn't hear it begin

var player: Player
var effects: Array[Effect] = []
var view := Bends.View.new()
var body := Bends.Body.new()
var voice := Bends.Voice.new()

var all: Effects
var _beer: BeerEffect = null
var _pill: Effect = null
var _pill_id := &""
var _controls: EffectControls = null
var _staggered := INF                 ## seconds since
var _stagger := 0.0


func _init(who: Player, of_all: Effects) -> void:
	player = who
	all = of_all
	if who.local != null:
		_controls = EffectControls.new(self)
		who.local.add_modifier(_controls)


# --- What the rules say ----------------------------------------------------------------------------------------------------

func hear(person: RunPerson) -> void:
	_hear_beer(person)
	if person.pill == _pill_id:
		return
	var was := _pill_id
	_pill_id = person.pill
	if _pill != null:
		_pill.wanted = 0.0
		_pill = null
		all.effect_ended.emit(player, was)
	var def := Content.find(&"pill", _pill_id) as PillDef if _pill_id != &"" else null
	if def == null:
		return
	var lasts := all.tuning.pill_lasts(_pill_id)
	var since := all.now() - (person.pill_until - lasts)
	_pill = _start(def.make(), 1.0, since)
	_pill.lasts = lasts
	if since < FRESH:
		all.effect_started.emit(player, _pill_id)
	if player.is_mine:
		all.say(def.words)


func _hear_beer(person: RunPerson) -> void:
	if person.beers > 0 and _beer == null:
		var since := all.now() - (person.beer_until - all.tuning.beer_seconds)
		_beer = _start(BeerEffect.new(), person.drunk(), since) as BeerEffect
	if _beer == null:
		return
	_beer.wanted = person.drunk()
	_beer.bottle_at = person.beer_until - all.tuning.beer_seconds if person.beers >= all.tuning.beers_most else INF


func _start(effect: Effect, wanted: float, since: float) -> Effect:
	effect.player = player
	effect.effects = all
	effect.wanted = wanted
	effect.begin(maxf(since, 0.0))
	effects.append(effect)
	return effect


## He has just been put somewhere else.
func stagger(much: float) -> void:
	_staggered = 0.0
	_stagger = much


## 1 at first, 0 once he has found his feet.
func staggers() -> float:
	return clampf(1.0 - _staggered / Effect.TUNING.places_staggers, 0.0, 1.0)


# --- Every picture -----------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	body.clear()
	voice.clear()
	for effect: Effect in effects.duplicate():
		effect.step(delta)
		if effect.is_over():
			_drop(effect)
			continue
		effect.show(body)
		effect.speak(voice)
	_staggered += delta
	var left := staggers()
	if left > 0.0:
		body.lean += Vector2(cos(_staggered * 11.0), 0.6 * sin(_staggered * 9.0)) * Effect.TUNING.places_leans * _stagger * left
		body.taller += 0.25 * _stagger * sin(_staggered * 24.0) * left * left
	_bend_body()
	if player.local != null:
		var much := Effect.TUNING.steady_double if Settings.steady_screen else 1.0
		all.screen.show_bends(view.double * much, view.turn.z * (Effect.TUNING.steady_sway if Settings.steady_screen else 1.0), view.lids, all.flash() if player.is_mine else 0.0)
		all.screen.show_strange(view.strange, view.hue, all.now(), 0.0 if Settings.steady_screen else 1.0)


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
		body.clear()
		_bend_body()
		if _controls != null:
			player.local.remove_modifier(_controls)
	if _controls != null:
		_controls.let_go()


func _bend_body() -> void:
	var look := player.look as PlayerFigure
	if look == null:
		return
	var figure := look.figure
	figure.treads = body.treads
	figure.lean = body.lean
	if body.hiccup > 0.0:
		figure.hiccup(body.hiccup)
	if body.taller != 0.0:
		figure.global_basis *= Basis.from_scale(Vector3(1.0 - body.taller * 0.5, 1.0 + body.taller, 1.0 - body.taller * 0.5))
