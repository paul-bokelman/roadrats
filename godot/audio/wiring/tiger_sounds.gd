class_name TigerSounds
extends SoundPart
## The tiger's voice and its cage. What it does it says itself (acts); the cage's door, bolt and straps come from the rules.

var _tiger: Tiger
var _cage: TigerCage
var _run: Run
var _breath: SoundLoop
var _slide: SoundLoop
var _roared := -INF
var _time := 0.0
var _walked := 0.0
var _at := Vector3.ZERO
var _cage_at := Transform3D.IDENTITY
var _door := false
var _latched := true
var _straps := 0


func setup(tiger: Tiger, cage: TigerCage, run: Run) -> void:
	_tiger = tiger
	_cage = cage
	_run = run
	_breath = Audio.loop(&"tiger_breath", tiger)
	_slide = Audio.loop(&"cage_slide", cage)
	_door = run.tiger.door_open
	_latched = run.tiger.latched
	_straps = run.tiger.straps
	tiger.acts.connect(_on_acts)
	run.cage_changed.connect(_on_cage_changed)


# --- Its voice ----------------------------------------------------------------------------------------------------------

func _on_acts(what: Tiger.Act) -> void:
	match what:
		Tiger.Act.YAWN: _says(&"tiger_chuff")
		Tiger.Act.PAW:
			_says(&"tiger_swipe")
			_says(&"tiger_hiss")
			after(T.hits_after, func() -> void: Audio.play(&"cage_rattle", _cage.global_position))
		Tiger.Act.LUNGE: _throws_itself(Tiger.TUNING.lunge_hits)
		Tiger.Act.RAM: _throws_itself(Tiger.TUNING.ram_hits)
		Tiger.Act.ROAR: _calls()
		Tiger.Act.SWIPE:
			_says(&"tiger_swipe")
			_says(&"tiger_snarl")
		Tiger.Act.LEAP: _says(&"tiger_lunge")
		Tiger.Act.MAUL: _says(&"tiger_snarl")
		Tiger.Act.EAT: _eats()
		Tiger.Act.FLINCH: _says(&"tiger_hiss")


func _says(id: StringName, volume := 1.0) -> void:
	Audio.play(id, _mouth(), volume)


func _mouth() -> Vector3:
	return _tiger.shown_transform() * Vector3(0.0, 0.7, 0.8)


func _throws_itself(hits: float) -> void:
	_says(&"tiger_lunge", 0.8)
	after(hits - _tiger.acted, func() -> void:
		Audio.play(&"cage_slam", _cage.global_position)
		after(0.25, func() -> void: Audio.play(&"cage_rattle", _cage.global_position, 0.6)))


## Growling in the cage, snarling as it gets worse, and out of it, not often, the roar.
func _calls() -> void:
	var worst := _run.tiger.mood() == RunTiger.Mood.OUT
	if worst and _time - _roared > T.roar_apart:
		_roared = _time
		_says(&"tiger_roar")
	elif _tiger.temper > 0.7:
		_says(&"tiger_snarl")
	else:
		_says(&"tiger_growl")


func _eats() -> void:
	if _tiger.act == Tiger.Act.EAT:
		_says(&"tiger_eat")
		after(T.eats_every * randf_range(0.8, 1.2), _eats)


func look(delta: float) -> void:
	if _tiger == null:
		return
	_time += delta
	var calm := _run.tiger.mood() == RunTiger.Mood.CALM and _tiger.act == Tiger.Act.NONE
	_breath.pitch = 1.0 + 0.09 * sin(_time * 0.21) * sin(_time * 0.057 + 1.0)      # (no two breaths quite alike)
	_breath.to(T.breath if calm else 0.0, 0.6)
	var at := _tiger.in_frame().origin
	_walked += minf(at.distance_to(_at), 2.0)
	_at = at
	if _walked > T.steps_every and not _tiger.lies:
		_walked = 0.0
		Audio.play(&"tiger_step", _tiger.global_position)
	_mind_sliding(delta)


# --- Its cage -----------------------------------------------------------------------------------------------------------

## The warning that it is going: heard from the first creep, louder and higher as it speeds up. On its straps it only gives a little.
func _mind_sliding(delta: float) -> void:
	var now := _cage.in_frame()
	var moves := now.origin.distance_to(_cage_at.origin) / delta
	_cage_at = now
	var from := T.creeps_from if _run.tiger.straps == 0 else T.gives_from
	var slides := _cage.ride != null and not _cage.is_held() and moves > from and moves < 8.0
	var fast := sqrt(clampf(moves / T.slides_fast, 0.0, 1.0))
	if slides:
		_slide.pitch = lerpf(0.8, 1.2, fast)
	_slide.to(lerpf(T.slide.x, T.slide.y, fast) if slides else 0.0, LOOKS_EVERY)


func _on_cage_changed() -> void:
	var now := _run.tiger
	var door := _cage.global_transform * Vector3(0.0, 0.8, TigerCage.DOOR_AT)
	if now.door_open != _door:
		_door = now.door_open
		var bursts := _door and (_latched or now.mood() == RunTiger.Mood.OUT)
		Audio.play(&"cage_burst" if bursts else &"cage_door", door)
	elif now.latched != _latched:
		Audio.play(&"cage_bolt", door)
	if now.straps != _straps:
		Audio.play(&"strap_on" if now.straps > _straps else &"strap_off", _cage.global_position)
	_latched = now.latched
	_straps = now.straps
