class_name CargoSounds
extends SoundPart
## The statue and its ropes: marble knocking in the slack, scraping over the planks, cracking, a piece snapping off, the whole
## of it going over; rope that creaks the more the looser it is, slips, and lets go. It finds every Lashing and every Statue
## by itself, whenever they join the place. (A piece snapping off is Things' break_up of stone: `marble_break`.)

const STONE := &"stone"

var lashings: Array[Lashing] = []

var _loads: Dictionary[Node3D, Array] = {}         ## a load -> [its scrape (SoundLoop), where it was on its ride or in the world, whether it rode, whether it stood]
var _loose: Dictionary[Lashing, PackedFloat32Array] = {}    ## how loose each rope was when last heard of
var _ropes: Dictionary[Lashing, int] = {}
var _creak_in := 3.0


func setup(place: Node) -> void:
	get_tree().node_added.connect(_on_joined)
	_search(place)


func _search(under: Node) -> void:
	_on_joined(under)
	for child: Node in under.get_children():
		_search(child)


func _on_joined(what: Node) -> void:
	if what is Lashing and what not in lashings:
		_follow.call_deferred(what as Lashing)
	elif what is Statue:
		var statue := what as Statue
		statue.cracked.connect(func(strength: float) -> void: Audio.play(&"marble_crack", statue.middle(), lerpf(0.5, 1.0, clampf(strength, 0.0, 1.0))))
		_carries.call_deferred(statue)


func _follow(lashing: Lashing) -> void:
	if not is_instance_valid(lashing) or lashing.load == null or lashing in lashings:
		return
	lashings.append(lashing)
	_ropes[lashing] = lashing.count()
	_loose[lashing] = PackedFloat32Array()
	lashing.worked.connect(_on_worked.bind(lashing))
	lashing.knocked.connect(_on_knocked.bind(lashing))
	lashing.let_go.connect(func(_rope: int, _by: Node) -> void: Audio.play(&"rope_off", _at(lashing)))
	lashing.changed.connect(_on_changed.bind(lashing))
	lashing.tree_exiting.connect(_forget.bind(lashing))
	_carries(lashing.load)


## A load that is heard to slide and to go over.
func _carries(load: LooseThing) -> void:
	if is_instance_valid(load) and not _loads.has(load):
		_loads[load] = [Audio.loop(&"marble_scrape", load), Vector3.INF, load.ride != null, true]


func _forget(lashing: Lashing) -> void:
	lashings.erase(lashing)
	_ropes.erase(lashing)
	_loose.erase(lashing)


func _at(lashing: Lashing) -> Vector3:
	return lashing.load.global_position + Vector3.UP * 0.6


func _is_stone(load: LooseThing) -> bool:
	return load is Thing and (load as Thing).def.made_of() == STONE


## A jolt worked it looser: it slips. Somebody pulled it tight: the cinch.
func _on_worked(rope: int, looseness: float, lashing: Lashing) -> void:
	var was := _loose[lashing]
	if was.size() <= rope:
		was.resize(rope + 1)
	var before := was[rope]
	was[rope] = looseness
	_loose[lashing] = was
	if looseness < before - 0.05:
		Audio.play(&"rope_tie", _at(lashing))
	elif looseness > before:
		Audio.play(&"rope_slip", _at(lashing), lerpf(T.slip_levels.x, T.slip_levels.y, looseness), lerpf(T.creak_pitches.x, T.creak_pitches.y, looseness))
		_creak_in = minf(_creak_in, 0.6)       # (and it complains straight after)


## The load came to the end of its slack.
func _on_knocked(strength: float, lashing: Lashing) -> void:
	var hard := clampf(strength, 0.0, 1.0)
	if _is_stone(lashing.load):
		Audio.play(&"marble_knock", lashing.load.global_position, lerpf(0.35, 1.2, hard))
	else:
		Audio.knock(&"wood", lashing.load.global_position, hard)
	if hard > 0.3:
		_creaks(lashing, _worst(lashing), hard)


func _on_changed(lashing: Lashing) -> void:
	var ropes := lashing.count()
	if ropes > _ropes[lashing]:
		Audio.play(&"rope_tie", _at(lashing))
	_ropes[lashing] = ropes
	var loose := _loose[lashing]
	for rope in loose.size():                  # (a rope that came or went is as loose as it says, not as the last one there was)
		loose[rope] = maxf(lashing.looseness(rope), 0.0)
	_loose[lashing] = loose


func look(delta: float) -> void:
	_creak(delta)
	for load: Node3D in _loads.keys():
		if is_instance_valid(load):
			_moves(load as LooseThing, delta)
		else:
			_loads.erase(load)


## Rope under load talks as the deck works: seldom when tight, all the time when nearly off.
func _creak(delta: float) -> void:
	var worst := -1.0
	var where: Lashing = null
	for lashing: Lashing in lashings:
		if lashing.count() == 0 or lashing.mount == null:
			continue
		var stands := lashing.mount.velocity.length() < 1.0      # (standing, only a rope well on its way talks: the engine shakes it)
		for rope in lashing.count():
			if lashing.looseness(rope) > worst and not (stands and lashing.looseness(rope) < T.creaks_standing):
				worst = lashing.looseness(rope)
				where = lashing
	if where == null:
		return
	_creak_in -= delta * lerpf(1.0, T.creaks_loose, clampf(worst, 0.0, 1.0)) * (2.0 if where.mount.felt.length() > T.creaks_from else 1.0)
	if _creak_in < 0.0:
		_creak_in = any(T.rope_creaks_every)
		_creaks(where, clampf(worst, 0.0, 1.0))


func _worst(lashing: Lashing) -> float:
	var out := 0.0
	for rope in lashing.count():
		out = maxf(out, lashing.looseness(rope))
	return out


## Louder and higher the looser it is: that is how it is told, before it lets go.
func _creaks(lashing: Lashing, loose: float, hard := 1.0) -> void:
	Audio.play(&"rope_creak", _at(lashing), lerpf(T.creak_levels.x, T.creak_levels.y, loose) * hard, lerpf(T.creak_pitches.x, T.creak_pitches.y, loose))


## It slides over what it stands on, or is dragged over the ground: it scrapes by how fast. Off its mount at speed: it has gone over.
func _moves(load: LooseThing, delta: float) -> void:
	var state: Array = _loads[load]
	var scrape := state[0] as SoundLoop
	var rides := load.ride != null
	var here := load.ride.global_transform.affine_inverse() * load.global_position if rides else load.global_position
	var was := state[1] as Vector3
	var fast := here.distance_to(was) / delta if was.is_finite() and rides == state[2] else 0.0
	var stands := not load is Statue or (load as Statue).stands()
	if _is_stone(load) and (state[2] and not rides or state[3] and not stands):
		Audio.play(&"marble_fall", load.global_position)
	state[1] = here
	state[2] = rides
	state[3] = stands
	var carried := load is Thing and ((load as Thing).held_by != null or (load as Thing).holders.size() > 1)
	var slides := fast > T.scrapes_from and fast < 30.0 and not carried and (rides or load.solid.linear_velocity.y > -1.5)
	scrape.pitch = 0.8 + 0.4 * clampf(fast / T.scrapes_full, 0.0, 1.0)
	scrape.to(clampf(fast / T.scrapes_full, 0.15, 1.2) if slides and _is_stone(load) else 0.0, LOOKS_EVERY)
