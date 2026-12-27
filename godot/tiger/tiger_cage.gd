class_name TigerCage
extends LooseThing
## The tiger's cage, on every machine: a heavy loose thing, held in its place on the trailer while a strap is done up. The host
## moves it. Its door, bolt, straps and hatch can be used by anybody; what comes of it the rules say (Cargo), and the cage
## shows it: set_state(). The tiger inside is measured from it.

signal handled(what: StringName, by: Node, which: int)      ## host: &"bolt", &"door", &"strap" (which one), or &"heave": back into its place
signal knocked(speed: float)                    ## host: something hit it, or it hit something, this hard

const INSIDE := Vector3(0.48, 1.14, 0.95)       ## its room: half of it to the sides and along, and how high
const FLOOR := 0.115
const MIDDLE_UP := 0.63
const DOOR_AT := 0.97                           ## its door, along +Z
const DOOR_MIDDLE := 0.52                       ## from its hinge
const OPEN_SOLID := 1.5              ## radians: open, what is solid of it stands straight ahead, or nobody would fit past it
const HATCH_AT := Vector3(0.0, 1.21, 0.42)

var numbers: CageTuning                         ## tuning, as what it is
var door_open := false
var latched := true
var hatch_open := false
var straps := 0                                 ## done up, so the rules say. Which of them: is_tight()
var mount: Ride = null                          ## what the straps are fixed to
var belts: Array[CageStrap] = []

var _heaves: Array[Interactable] = []           ## to lift it back up, on its sides
var _chosen := 0                                ## which straps somebody left done up, a bit for each
var _springs := false                           ## the next time the door opens, it flies open
var _lifts := false                             ## it is on its way back up
var _looks := 0
var _slack: CageSlack
var _blow := Vector3.ZERO           ## speed lost in the blow that is going on
var _blow_steps := 0

var _door := 0.0                                ## 0 shut, 1 open, as seen
var _door_time := 0.5
var _bolt := 0.0
var _hatch := 0.0
var _tip := Vector2.ZERO                        ## how far over it leans: to its left, to its front
var _tip_speed := Vector2.ZERO
var _racked := 0.0                              ## the model's Rack, as shown
var _bends: Array[MeshInstance3D] = []          ## everything that has one
var _rattles := 0.0                             ## how much its loose parts shake, 0 to 1
var _time := 0.0
var _pull := 0.0                                ## 1: just caught by a strap, 0: in its place
var _pulled_from := Transform3D.IDENTITY
var _speed := Vector3.ZERO
var _quiet := 0.5

@onready var _door_part: Node3D = look.find_child("Door", true, false) as Node3D
@onready var _bolt_part: Node3D = look.find_child("Bolt", true, false) as Node3D
@onready var _hatch_part: Node3D = look.find_child("Hatch", true, false) as Node3D
@onready var _door_shape: CollisionShape3D = $Body/Door
@onready var _hatch_shape: CollisionShape3D = $Body/Hatch
@onready var _door_use: Interactable = $Body/Door/Interactable
@onready var _bolt_use: Interactable = $Body/Bolt/Interactable
@onready var _hatch_use: Interactable = $Body/Hatch/Interactable
@onready var _lock_part: Node3D = look.find_child("Lock", true, false) as Node3D
@onready var _bars: Array[Node3D] = [look.find_child("Bar1", true, false) as Node3D, look.find_child("Bar2", true, false) as Node3D]
@onready var _bolt_rest: Vector3 = _bolt_part.position


func _ready() -> void:
	numbers = tuning as CageTuning
	_slack = CageSlack.new(numbers)
	super()
	for part: String in ["Left", "Right", "Back"]:
		var use := _solid_part(part).get_node("Interactable") as Interactable
		use.seen_at = $MiddlePlace as Node3D
		use.used.connect(_on_used.bind(&"heave"))
		_heaves.append(use)
	for part: Array in [[_door_use, &"door", $DoorPlace], [_bolt_use, &"bolt", $BoltPlace], [_hatch_use, &"hatch", $HatchPlace]]:
		var use := part[0] as Interactable
		use.seen_at = part[2] as Node3D
		use.used.connect(_on_used.bind(part[1] as StringName))
	Net.player_ready.connect(func(id: int) -> void:
		Net.tell(id, self, &"set_hatch", [hatch_open])
		Net.tell(id, self, &"choose", [_chosen]))
	for part: Node in look.find_children("*", "MeshInstance3D", true, false):
		if (part as MeshInstance3D).find_blend_shape_by_name(&"Rack") >= 0:
			_bends.append(part as MeshInstance3D)
	_show_uses()


func _solid_part(part: String) -> Node:
	return solid.get_node(part)


## In its place on the trailer, with this many straps there and all of them done up. On every machine.
func load_on(onto: Ride) -> void:
	mount = onto
	for i in numbers.straps_at.size():
		var belt := CageStrap.create(self, i)
		add_child(belt)
		belts.append(belt)
	put_on(onto, stands())                  # (on the others until they hear where it really is: they may join late, and the line is bad)
	set_state(false, true, belts.size())


## Where it stands, seen from what it is strapped to.
func stands() -> Transform3D:
	return Transform3D(Basis.IDENTITY, numbers.stands_at + Vector3(0.0, mount.deck_height, 0.0))


func _on_used(by: Node, what: StringName) -> void:
	if what == &"hatch":
		Net.tell_all(self, &"set_hatch", [not hatch_open])
	elif what == &"door" and latched and not door_open:
		handled.emit(&"bolt", by, -1)
	else:
		handled.emit(what, by, -1)


# --- What the rules say, on every machine ------------------------------------------------------------------------------------------------

## burst: the tiger did it.
func set_state(is_open: bool, is_latched: bool, done_up: int, burst := false) -> void:
	if is_open != door_open:
		_door_time = numbers.burst_seconds if burst or _springs else numbers.door_seconds
		_springs = false
	door_open = is_open
	latched = is_latched
	if done_up != straps:
		_strap(done_up)
	_show_uses()


func set_hatch(on: bool) -> void:
	hatch_open = on
	_hatch_shape.set_deferred(&"disabled", on)
	_show_uses()


func _show_uses() -> void:
	_door_use.prompt = "Shut" if door_open else "Unbolt" if latched else "Open"
	_bolt_use.prompt = "Unbolt" if latched else "Bolt"
	_bolt_use.enabled = not door_open
	_hatch_use.prompt = "Shut" if hatch_open else "Open"
	for belt: CageStrap in belts:
		belt.show_use()


func springs() -> void:
	_springs = true


## Which straps are meant, a bit for each. The rules only count them: too many here, and the last ones are off; too few, and the first are on.
func choose(which: int) -> void:
	_chosen = which
	_show_belts()


func tight_ones() -> int:
	var out := 0
	for i in belts.size():
		out |= 1 << i if belts[i].is_tight() else 0
	return out


func first_undone() -> int:
	for i in belts.size():
		if not belts[i].is_tight():
			return i
	return 0


func _show_belts() -> void:
	var on: Array[bool] = []
	for i in belts.size():
		on.append(_chosen & 1 << i != 0)
	while on.count(true) > straps:
		on[on.rfind(true)] = false
	while on.count(true) < straps:
		on[on.find(false)] = true
	for i in belts.size():
		belts[i].set_tight(on[i])


## Held: the straps carry it, and it is no loose thing until the last of them is off.
func is_held() -> bool:
	return straps > 0


func _strap(done_up: int) -> void:
	var was := is_held()
	straps = done_up
	_show_belts()
	if not is_mine or was == is_held():
		return
	if is_held():
		solid.freeze = true
		_pulled_from = in_frame()
		_pull = 1.0
	else:
		solid.freeze = false
		solid.sleeping = false
		_quiet = 0.5


## Near enough to its place, on its feet and still: a strap reaches over it.
func can_strap() -> bool:
	if mount == null or ride != mount:
		return false
	var off := stands().affine_inverse() * in_frame()
	return is_held() or (off.origin.length() < numbers.straps_within and off.basis.y.y > 0.94 and off.basis.z.z > 0.85)


## Whether a place in the world is in its room.
func holds(place_there: Vector3) -> bool:
	var at := global_transform.affine_inverse() * place_there
	return absf(at.x) < INSIDE.x and absf(at.z) < INSIDE.z and at.y > 0.0 and at.y < 1.2


# --- Moving --------------------------------------------------------------------------------------------------------------------------------------

## Host: back into its place on the trailer, in an arc, if that is near enough. Returns false if it isn't.
func heave() -> bool:
	if not can_heave():
		return false
	solid.freeze = true
	change_to(mount)
	_pulled_from = in_frame()
	_pull = 1.0
	_lifts = true
	return true


func can_heave() -> bool:
	return mount != null and not can_strap() and not mount.is_tipped() and not _lifts \
			and global_position.distance_to(mount.global_transform * stands().origin) < numbers.heave_within


func _physics_process(delta: float) -> void:
	_looks = (_looks + 1) % 30
	if _looks == 0 and _door >= 0.98 and _door_shape.disabled:
		_door_shape.disabled = not _has_room_for_door()
	if _looks == 0 and _heaves[0].enabled != can_heave():
		for use: Interactable in _heaves:
			use.enabled = can_heave()
	if is_mine and (is_held() or _lifts):
		begin_step()
		_pull = move_toward(_pull, 0.0, delta / (numbers.heave_seconds if _lifts else numbers.pulled_seconds))
		var at := stands().interpolate_with(_pulled_from, smoothstep(0.0, 1.0, _pull))
		if straps == 1 and belts.size() > 1 and _pull <= 0.0:
			at *= _slack.step(ride.felt if ride != null else Vector3.ZERO, numbers.straps_at[maxi(0, belts.find_custom(func(one: CageStrap) -> bool: return one.is_tight()))], delta)
		else:
			_slack.stop()
		at.origin.y += pow(sin(PI * _pull), 2.0) * numbers.heave_high if _lifts else 0.0
		_set_body(at)
		end_step(delta)
		_sound(delta)
		if _lifts and _pull <= 0.0:
			_lifts = false
			solid.freeze = is_held()
			solid.linear_velocity = Vector3.ZERO
			solid.angular_velocity = Vector3.ZERO
	else:
		if is_mine:
			_creep()
		super(delta)
		if is_mine:
			_feel_knocks(delta)
	_rock(delta)


## Loose on the planks it doesn't stick: on a slope it creeps, the steeper the faster, so that somebody can see it go and shout.
func _creep() -> void:
	solid.physics_material_override.friction = numbers.grips_planks if ride != null else numbers.grips_ground
	if ride == null or solid.sleeping:
		return
	var slides := Vector3(solid.linear_velocity.x, 0.0, solid.linear_velocity.z)
	var most := numbers.creeps_most.x if slides.z < -absf(slides.x) else numbers.creeps_most.y
	solid.apply_central_force(-slides.normalized() * minf(pow(slides.length() / numbers.creeps, 4.0), most) * solid.mass)


## Iron, and every machine hears it.
func _sound(delta: float) -> void:
	_heard -= delta
	var moves := (_now.origin - _before.origin) / delta
	var knock := moves.distance_to(_was)
	_was = moves
	if knock > numbers.bangs_from and _heard <= 0.0:
		_heard = 0.25
		Audio.knock(&"metal", global_position, clampf(knock / numbers.bangs_most, 0.0, 1.0))


## Held to a trailer that tips over it stays on it.
func has_left(margin: float) -> bool:
	return not is_held() and super(margin)


## One blow is spread over several steps, now two and now four: it counts as a whole.
func _feel_knocks(delta: float) -> void:
	_quiet -= delta
	var now_speed := solid.linear_velocity
	var lost := now_speed - _speed
	_speed = now_speed
	if _quiet > 0.0:
		_blow = Vector3.ZERO
		_blow_steps = 0
		return
	var goes_on := lost.length() > numbers.blow_from
	if goes_on:
		_blow += lost
		_blow_steps += 1
	if _blow_steps == 0 or goes_on and _blow_steps < numbers.blow_steps:
		return
	var knock := _blow.length()
	var lost_ahead := _blow.z < -knock * 0.7
	_blow = Vector3.ZERO
	_blow_steps = 0
	if knock > numbers.knock_from:
		_quiet = numbers.knock_every
		knocked.emit(knock)
		if ride != null and knock >= numbers.bursts_from and lost_ahead and ride.forward_speed() > numbers.vaults_from:
			solid.linear_velocity += Vector3(0.0, numbers.vaults.x, numbers.vaults.y)      # (over the edge, onto the truck)
			_speed = solid.linear_velocity


func _turned(by: float) -> void:
	super(by)
	_quiet = 0.2


## The tiger throws itself against it. way: seen from the cage. On every machine.
func strike(way: Vector3) -> void:
	_tip_speed += Vector2(way.x, way.z).normalized() * sqrt(numbers.stiff)
	_rattles = 1.0
	if is_mine and not is_held():
		solid.apply_impulse(global_basis.orthonormalized() * Vector3(way.x, 0.25, way.z) * numbers.strike if ride == null else solid.global_basis * Vector3(way.x, 0.25, way.z) * numbers.strike, Vector3.UP * 0.8)


func _rock(delta: float) -> void:
	_tip_speed += (-_tip * numbers.stiff - _tip_speed * numbers.drag) * delta
	_tip += _tip_speed * delta


## Over on its edge, about where it stands. How far out of true it bends the model shows (Rack).
func _rocked() -> Transform3D:
	if _tip.length_squared() < 0.00001:
		return Transform3D.IDENTITY
	var tip := _tip.limit_length(1.2)
	var loose := 0.45 if is_held() else 0.8
	var edge := Vector3(0.5 * signf(tip.x), 0.0, 0.0)
	var over := Basis(Vector3.BACK, -tip.x * numbers.tips * loose)
	var out := Transform3D(over, edge - over * edge)
	edge = Vector3(0.0, 0.0, 0.95 * signf(tip.y))
	over = Basis(Vector3.RIGHT, tip.y * numbers.tips * 0.5 * loose)
	out = Transform3D(over, edge - over * edge) * out
	return out


## How roughly it is carried along.
func _speed_felt() -> float:
	return ride.felt.length() if ride != null else 0.0


func shown_transform() -> Transform3D:
	return super() * _rocked()


func _process(delta: float) -> void:
	super(delta)
	_move_parts(delta)


## Solid all at once inside the truck's tailgate, the door would lever the whole cage over it.
func _has_room_for_door() -> bool:
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = _door_shape.shape
	room.transform = solid.global_transform * _door_shape.transform
	room.collision_mask = Layers.DECK | Layers.WORLD
	return get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty()


func _move_parts(delta: float) -> void:
	var was := _door
	_door = move_toward(_door, 1.0 if door_open else 0.0, delta / _door_time)
	_bolt = move_toward(_bolt, 0.0 if latched and not door_open else 1.0, delta / 0.15)
	_hatch = move_toward(_hatch, 1.0 if hatch_open else 0.0, delta / 0.4)
	if _door_time == numbers.burst_seconds and _door > 0.99:
		_tip_speed.y += 6.0
		_door_time = numbers.door_seconds
	_time += delta
	_rattles = move_toward(_rattles, clampf(_speed_felt() * numbers.rattles, 0.0, 0.35), delta * 1.2)
	var shake := sin(_time * 47.0) * _rattles
	_door_part.rotation.y = smoothstep(0.0, 1.0, _door) * numbers.door_open + (absf(shake) * 0.05 + maxf(_tip.y, 0.0) * 0.07) * (1.0 - _door)
	_bolt_part.position.x = _bolt_rest.x + _bolt * numbers.bolt_slides
	_lock_part.rotation.z = -_bolt * numbers.lock_hangs + shake * 0.12
	_hatch_part.rotation.x = -smoothstep(0.0, 1.0, _hatch) * numbers.hatch_open - absf(shake) * 0.06 * (1.0 - _hatch)
	for i in 2:
		_bars[i].rotation = Vector3(sin(_time * 39.0 + i), 0.0, sin(_time * 53.0 + i * 2.0)) * _rattles * 0.11
	var racked := _tip.x * numbers.racks
	if absf(racked - _racked) > 0.003:
		_racked = racked
		for part: MeshInstance3D in _bends:
			part.set_blend_shape_value(part.find_blend_shape_by_name(&"Rack"), _racked)
	if _door != was:
		var open_to := clampf(_door_part.rotation.y, -OPEN_SOLID, OPEN_SOLID)
		_door_shape.position = _door_part.position + Basis(Vector3.UP, open_to) * Vector3(-DOOR_MIDDLE, 0.64, 0.0)
		_door_shape.rotation.y = open_to
		_door_shape.disabled = _door > 0.02 and (_door < 0.98 or not _has_room_for_door())
