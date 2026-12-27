class_name Cargo
extends Node
## The tiger and its cage in a run: add one beside them on every machine and call setup(). On the host what people, the road
## and the tiger do goes to the rules (Run); on every machine the cage shows what the rules say.
##   throw_meat(from, speed): meat to throw, on the host.      tiger.offer_meat(what): meat in somebody's hand

const LOOKS_EVERY := 12             ## steps

var run: Run
var cage: TigerCage
var tiger: Tiger

var _rules: RunTuning
var _metres: Callable
var _steps := 0
var _aboard := true
var _made := 0                      ## pieces of meat
var _fed: Array[Node3D] = []        ## that the rules have heard of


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
		cage.knocked.connect(func(speed: float) -> void: run.hit_cage(speed))
		tiger.came_in.connect(_on_came_in)
		tiger.ate.connect(func(what: Node3D) -> void: Net.tell_all(self, &"take_meat", [NodePath(what.name)]))
	_show()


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


func add_meat(number: int) -> void:
	add_child(Meat.create("Meat%d" % number))


func take_meat(which: NodePath) -> void:
	var meat := get_node_or_null(which)
	if meat != null:
		meat.queue_free()


# --- The host --------------------------------------------------------------------------------------------------------------

## from, speed: in the world.
func throw_meat(from: Transform3D, speed: Vector3) -> Meat:
	_made += 1
	Net.tell_all(self, &"add_meat", [_made])
	var meat := get_node("Meat%d" % _made) as Meat
	meat.put_at(from)
	meat.solid.linear_velocity = speed
	tiger.offer_meat(meat)
	return meat


func _on_handled(what: StringName, _by: Node) -> void:
	match what:
		&"bolt": run.set_latch(not run.tiger.latched)
		&"door":
			if not cage.door_open:
				run.open_door()
			elif not tiger.is_in_door() and not tiger.wants_out:       # (nobody shuts a door on that)
				run.shut_door()
		&"heave": cage.heave()
		&"strap": _on_strap()


## One of the cage's own may be several of the rules'.
func _on_strap() -> void:
	var before := _belts()
	var undoes := cage.is_held() and before == cage.belts.size()
	if undoes or cage.can_strap():
		while _belts() == before and (run.undo_strap() if undoes else run.fasten_strap()):
			pass


func _on_came_in() -> void:
	run.throw_meat()
	for meat: Meat in Meat.all:
		if cage.holds(meat.global_position) and meat not in _fed:
			_fed.append(meat)


func _physics_process(_delta: float) -> void:
	_steps += 1
	if run == null or not tiger.is_mine or not Net.is_host() or _steps % LOOKS_EVERY != 0 or run.tiger.cage == RunTiger.Cage.GONE:
		return
	var says := run.tiger
	tiger.mood = says.mood()
	tiger.wants_out = not says.in_cage and tiger.inside
	tiger.breaks_soon = not says.door_open and says.hunger + _rules.hunger_per_second * Tiger.TUNING.warns_seconds > says.breaks_at()
	_mind_meat()
	_mind_place()


## Meat that has come to it in there.
func _mind_meat() -> void:
	_fed = _fed.filter(func(each: Variant) -> bool: return is_instance_valid(each))
	for meat: Meat in Meat.all:
		if meat in _fed or not cage.holds(meat.global_position) or not tiger.inside or tiger.wants_out and not cage.door_open:
			continue
		if run.throw_meat():
			_fed.append(meat)
			tiger.smells(meat)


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
