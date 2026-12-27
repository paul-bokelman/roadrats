class_name Cargo
extends Node
## The tiger and its cage in a run: add one beside them on every machine, call setup(), and feeds_on() with the place's Things. On
## the host what people, the road and the tiger do goes to the rules (Run); on every machine the cage shows what the rules say.
##   Any Thing of the kind `meat` feeds it in the cage (thrown in, or put through the hatch) and lures it anywhere else.
##   shut_in(): host. It is in its cage again, bolted, and not angry: for a crew that starts anew.

const LOOKS_EVERY := 12             ## steps
const MEAT := &"meat"
const FALLS := Vector3(0.0, 0.45, 0.42)     ## through the hatch to there: clear of it, or it would catch it again

var run: Run
var cage: TigerCage
var tiger: Tiger
var hatch: Socket                   ## takes meat while it is open

var _rules: RunTuning
var _things: Things
var _metres: Callable
var _steps := 0
var _aboard := true
var _fed: Array[Thing] = []         ## that the rules have heard of


## metres: where a place in the world is along the route.
func setup(the_run: Run, rules: RunTuning, the_cage: TigerCage, the_tiger: Tiger, metres: Callable) -> void:
	run = the_run
	_rules = rules
	cage = the_cage
	tiger = the_tiger
	_metres = metres
	run.cage_changed.connect(_show)
	run.mood_changed.connect(func(_mood: RunTiger.Mood) -> void: _show())
	if Net.is_host():
		cage.handled.connect(_on_handled)
		cage.knocked.connect(_on_knocked)
		tiger.came_in.connect(_on_came_in)
	_show()


## Every machine. Whose meat it eats.
func feeds_on(things: Things) -> void:
	_things = things
	hatch = Socket.new()
	hatch.name = "TakesMeat"
	hatch.takes = [MEAT]
	hatch.prompt = "Feed it"
	hatch.position = TigerCage.HATCH_AT
	hatch.enabled = cage.hatch_open
	cage.add_child(hatch)
	if Net.is_host():
		hatch.filled.connect(func(_thing: Thing, _by: Player) -> void:
			_things.put_out(MEAT, cage.in_frame() * Transform3D(Basis.IDENTITY, FALLS), Vector3.DOWN, cage.ride))
		tiger.ate.connect(func(what: Node3D) -> void:
			if what is Thing:
				_things.take_away(what as Thing))


# --- Every machine -------------------------------------------------------------------------------------------------------

func _show() -> void:
	var says := run.tiger
	var burst := says.door_open and not cage.door_open and not says.in_cage
	cage.set_state(says.door_open, says.latched, _belts(), burst)
	tiger.mood = says.mood()
	tiger.wants_out = not says.in_cage and tiger.inside


## The rules' straps on the cage's own: as many of them as are there.
func _belts() -> int:
	return ceili(float(run.tiger.straps) * cage.belts.size() / _rules.straps) if run.tiger.cage == RunTiger.Cage.ABOARD else 0


# --- The host --------------------------------------------------------------------------------------------------------------

func shut_in() -> void:
	tiger.put_in_cage()
	run.move_tiger(true)
	while run.tiger.mood() == RunTiger.Mood.ANGRY and run.throw_meat():      # (or it would be out again at once)
		pass
	run.shut_door()
	run.set_latch(true)


func _on_handled(what: StringName, _by: Node, which := -1) -> void:
	match what:
		&"bolt": run.set_latch(not run.tiger.latched)
		&"door":
			if not cage.door_open:
				run.open_door()
			elif not tiger.is_in_door() and not tiger.wants_out:       # (nobody shuts a door on that)
				run.shut_door()
		&"heave": cage.heave()
		&"strap": _on_strap(which)


## which: -1 for any of them. One of the cage's own may be several of the rules'.
func _on_strap(which: int) -> void:
	if which < 0:
		which = cage.belts.size() - 1 if cage.straps == cage.belts.size() else cage.first_undone()
	var undoes := cage.belts[which].is_tight()
	if run.tiger.cage != RunTiger.Cage.ABOARD or not undoes and not cage.can_strap():
		return
	var before := _belts()
	Net.tell_all(cage, &"choose", [cage.tight_ones() ^ 1 << which])
	while _belts() == before and (run.undo_strap() if undoes else run.fasten_strap()):
		pass


## Thrown against something while it is loose, it bursts open.
func _on_knocked(speed: float) -> void:
	run.hit_cage(speed)
	if speed >= cage.numbers.bursts_from and not cage.door_open:
		Net.tell_all(cage, &"springs")
		run.set_latch(false)
		run.open_door()


func _on_came_in() -> void:
	run.throw_meat()
	for thing: Thing in Thing.all:
		if thing.kind == MEAT and thing not in _fed and cage.holds(thing.global_position):
			_fed.append(thing)


func _physics_process(_delta: float) -> void:
	_steps += 1
	if run == null or _steps % LOOKS_EVERY != 0:
		return
	if hatch != null:
		hatch.enabled = cage.hatch_open
	if not tiger.is_mine or not Net.is_host() or run.tiger.cage == RunTiger.Cage.GONE:
		return
	var says := run.tiger
	tiger.mood = says.mood()
	tiger.wants_out = not says.in_cage and tiger.inside
	tiger.breaks_soon = not says.door_open and says.hunger + _rules.hunger_per_second * Tiger.TUNING.warns_seconds > says.breaks_at()
	if _things != null:
		_mind_meat()
	_mind_place()
	if says.in_cage != tiger.inside and (says.in_cage or not says.door_open):      # (something has put it elsewhere: a pill)
		run.move_tiger(tiger.inside)


func _mind_meat() -> void:
	_fed = _fed.filter(func(each: Variant) -> bool: return is_instance_valid(each))
	for thing: Thing in Thing.all:
		if thing.kind != MEAT or thing in _fed:
			continue
		tiger.offer_meat(thing)
		if thing.is_free() and cage.holds(thing.global_position) and tiger.inside and (not tiger.wants_out or cage.door_open) and run.throw_meat():
			_fed.append(thing)
			tiger.smells(thing)


## Whether it is still on something of the rig.
func _mind_place() -> void:
	var aboard := cage.ride != null
	if aboard and not _aboard:
		run.load_cage()
	elif not aboard and (_aboard or cage.is_resting()):
		var at := _metres.call(cage.global_position) as float
		if _aboard or absf(at - run.tiger.cage_at) > 1.0:
			run.drop_cage(at)
	_aboard = aboard
