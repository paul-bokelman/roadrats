class_name Thing
extends LooseThing
## Any object in the world: a rigid body whose properties are its ThingDef's. It rides, slides, falls off and is synced as
## every LooseThing; here is what else can happen to it: it is in somebody's hands, hits somebody, is eaten, breaks, sheds, lies as ground.
## In a scene: thing.tscn with a `kind`. While playing: Things.put_out(). The host decides everything about it.
## Asleep in the world it does nothing at all, on any machine; asleep on a Ride it only goes along.

signal impact(strength: float, stuff: ThingDef.Stuff)    ## on every machine: it hit something. strength: 0 to 1
signal stirred                                           ## it is awake: taken, pushed, or only nudged (what rests on it looks: ThingGround)

const TUNING: ThingsTuning = preload("res://things/things_tuning.tres")
const GLINT: Material = preload("res://things/glint.tres")
const SMALL_SIGHT := 60.0             ## metres: something small is no longer drawn
const NO_SHADOW := 0.7                ## metres: anything smaller all round casts none
const CALM := 0.4                     ## seconds without news, on the other machines

static var all: Array[Thing] = []

@export var kind := &""

var def: ThingDef
var held_by: Hands = null             ## in his hands alone: he places it
var holders: Array[Hands] = []        ## of something heavy: who has hold of it
var thrown_by: Player = null          ## host: until it lies still, it never hits him
var kept_by: Socket = null            ## it sits in one
var contents: ThingContents = null    ## null: there is nothing in it
var lid: ThingLid = null
var parts: ThingParts                 ## of its model, that come and go
var ground: ThingGround = null        ## it `lays`: lying still in the world it is ground. Null: it never is

var _speed := Vector3.ZERO            ## one step ago, seen from what it rides on
var _unheard := 0.0
var _calm := 0.0
var _creeps := 0.0                    ## seconds it has hardly moved
var _spared: Dictionary[int, float] = {}       ## seconds, by player
var _layer := 0
var _mask := 0
var _left: Hands = null               ## whose hands it has just left


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)
	if def != null and def.is_small():           # (nobody keeps an exception for a body that is gone)
		for player: Player in Player.everyone:
			if is_instance_valid(player.mover):
				player.mover.remove_collision_exception_with(solid)


func _ready() -> void:
	def = Content.find(&"thing", kind) as ThingDef
	assert(def != null, "no thing is called '%s'" % kind)
	_build()
	super()
	_layer = solid.collision_layer
	_mask = solid.collision_mask
	solid.sleeping_state_changed.connect(_on_sleeping_changed)
	if def.is_small():
		for player: Player in Player.everyone:
			let_through(player)


## The piece is taken apart: its shapes are the body's, its models the look's.
func _build() -> void:
	var piece := def.piece.instantiate()
	for part: Node in piece.get_children():
		var shape := part as CollisionShape3D
		part.owner = null
		piece.remove_child(part)
		(solid if shape != null else look).add_child(part)
	piece.free()
	if not def.looks.is_empty():
		look.add_child(def.looks[posmod(String(name).hash(), def.looks.size())].instantiate())
	_glint(true)
	parts = ThingParts.new(self)
	if def.empty_look != null:
		parts.add_empty(self)
	var size := HoldPose.box(solid).size
	for model: GeometryInstance3D in look.find_children("*", "GeometryInstance3D", true, false):
		if def.is_small():
			model.visibility_range_end = SMALL_SIGHT
		if size[size.max_axis_index()] < NO_SHADOW:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid.mass = def.mass
	solid.angular_damp = TUNING.turns_least if def.rolls else TUNING.turns_most
	var feel := PhysicsMaterial.new()
	feel.friction = def.friction
	feel.bounce = def.bounce
	solid.physics_material_override = feel
	if def.amount > 0.0:
		contents = ThingContents.new(self)
	if def.opens != 0.0:
		lid = ThingLid.new()
		lid.name = "Lid"
		add_child(lid)
		lid.setup(self)
	if lid != null or def.gives != &"" or def.is_small():
		var use := ThingUse.new()
		use.name = "Use"
		use.setup(self)
		solid.add_child(use)
	if def.lays:
		ground = ThingGround.new()
		ground.setup(self)


# --- For everybody ------------------------------------------------------------------------------------------------------

## What stands in for it whatever part of it was hit; null: it isn't one.
static func of_node(hit: Node) -> Thing:
	if hit is CollisionShape3D:
		hit = hit.get_parent()
	if hit is ThingGround:
		return (hit as ThingGround).thing
	return LooseThing.of(hit) as Thing


## The middle of it, in the world.
func middle() -> Vector3:
	return place() * HoldPose.box(solid).get_center()


## Metres from there to the nearest part of the box round it.
func distance_to(point: Vector3) -> float:
	var at := place()
	var box := HoldPose.box(solid)
	return point.distance_to(at * (at.affine_inverse() * point).clamp(box.position, box.end))


func is_free() -> bool:
	return held_by == null and holders.is_empty() and visible


func is_resting() -> bool:
	return solid.sleeping or is_laid()


## It lies still in the world as ground: nothing pushes it, wheels and feet go over it. Picking it up ends that.
func is_laid() -> bool:
	return ground != null and ground.laid


## What it is called now.
func title() -> String:
	return def.empty_title if def.empty_title != "" and contents != null and contents.is_empty() else def.title


## What the punch button does with it now: a bottle that is empty is only thrown.
func work() -> ThingDef.Work:
	return ThingDef.Work.NOTHING if contents != null and contents.is_empty() else def.work


## Host: pushes it, in the world: kilos times metres a second. (Hits.strike)
func knock(impulse: Vector3, by: Player = null) -> void:
	if held_by != null or solid.freeze:
		return
	thrown_by = by
	stir()
	var push := (impulse / def.mass).limit_length(16.0)
	solid.linear_velocity += frame().basis.inverse() * push
	var over := push.length() * 0.5
	solid.angular_velocity += Vector3(randf_range(-over, over), randf_range(-over, over), randf_range(-over, over))
	if def.breaks_at > 0.0 and push.length() > def.breaks_at:
		Things.here(self).break_up(self)


func _glint(on: bool) -> void:
	if def.glints:
		for model: GeometryInstance3D in look.find_children("*", "GeometryInstance3D", true, false):
			model.material_overlay = GLINT if on else null


## What is in it knocks about: heard on this machine, so whoever calls it is on every one.
func rattle() -> void:
	if def.rattles != &"" and contents != null and not contents.is_empty():
		Audio.play(def.rattles, global_position)


func let_through(player: Player) -> void:
	player.mover.add_collision_exception_with(solid)


# --- In somebody's hands (Hands; on every machine) --------------------------------------------------------------------------

func enter_hand(hands: Hands) -> void:
	leave_socket()
	held_by = hands
	_glint(false)
	rattle()
	_take_out_of_physics()
	if def.money > 0 and Net.is_host():
		Things.here(self).pocket.call_deferred(self, hands.player)


func leave_hand() -> void:
	_left = held_by
	held_by = null
	_glint(true)
	_put_into_physics()


## Every step while he has it. at: seen from what he rides on.
func in_hand_at(on: Ride, at: Transform3D) -> void:
	ride = on
	_put(at, Vector3.ZERO)
	_speed = Vector3.ZERO


## Host: out of his hands it goes, this fast (seen from what he rides on).
func fly(velocity: Vector3, turning: Vector3, by: Player) -> void:
	thrown_by = by
	_spared.clear()
	stir()
	if ground != null and is_instance_valid(_left) and by == null and turning == Vector3.ZERO and ride == null:
		var laid: Variant = ground.before(_left.player)        # (put down: it is laid before him)
		if laid != null:
			_put(laid as Transform3D, Vector3.ZERO)
			velocity = Vector3.ZERO
	_left = null
	solid.linear_velocity = velocity
	solid.angular_velocity = turning
	_speed = velocity
	_was = velocity
	_unheard = 0.05


## It was drawn there until now, and glides from there to where it is.
func seen_at(at: Transform3D) -> void:
	_slip.begin(at, _really())


## Everybody: it sits in that socket now.
func rest_in(socket: Socket) -> void:
	held_by = null
	kept_by = socket
	_put_into_physics()
	solid.freeze = true
	var seen := look.global_transform
	ride = socket.ride()
	_put(frame().affine_inverse() * socket.global_transform, Vector3.ZERO)
	_slip.begin(seen, _really())


func leave_socket() -> void:
	if kept_by != null:
		kept_by.kept = null
		kept_by = null
		solid.freeze = not is_mine


## Everybody: it is shut in something else, out of sight. Out again: at, seen from what `box` rides on.
func stow() -> void:
	hide()
	look.hide()
	_take_out_of_physics()


func unstow(box: Thing, at: Transform3D) -> void:
	show()
	look.show()
	ride = box.ride
	_put(box.in_frame() * at, Vector3.ZERO)
	_put_into_physics()


func _take_out_of_physics() -> void:
	_lift()
	solid.freeze = true
	solid.collision_layer = 0
	solid.collision_mask = 0
	_wake()


func _put_into_physics() -> void:
	solid.collision_layer = _layer
	solid.collision_mask = _mask
	solid.freeze = not is_mine
	solid.sleeping = false
	_wake()


# --- Every step -----------------------------------------------------------------------------------------------------------------

## Host: whoever moves it by hand wakes it first (its body only tells when something else does).
func stir() -> void:
	solid.sleeping = false
	_wake()


func _wake() -> void:
	_lift()
	stirred.emit()
	_calm = 0.0
	set_physics_process(true)
	set_process(true)


func _doze() -> void:
	set_physics_process(false)
	set_process(false)
	thrown_by = null
	look.global_transform = global_transform
	if ground != null and ride == null and kept_by == null and is_free():
		_lay()


func _on_sleeping_changed() -> void:
	if not solid.sleeping and not is_laid():
		_wake()


## Still, in the world: it is ground now (ThingGround), and its own body is out of the way.
func _lay() -> void:
	ground.lay(place())
	solid.freeze = true
	solid.collision_layer = 0
	solid.collision_mask = 0


## Whatever moves it makes a loose thing of it again first.
func _lift() -> void:
	if not is_laid():
		return
	ground.lift()
	solid.collision_layer = _layer
	solid.collision_mask = _mask
	solid.freeze = not is_mine
	solid.sleeping = false


func _put(at: Transform3D, velocity: Vector3) -> void:
	super(at, velocity)
	_was = velocity
	if is_node_ready():
		_wake()


func _turned(by: float) -> void:
	super(by)
	_unheard = 0.05


func _physics_process(delta: float) -> void:
	if held_by != null or not visible:
		return
	if solid.freeze and is_mine:              # (in a socket)
		_go_along()
		return
	if is_mine and solid.sleeping:
		if ride == null:
			_doze()
			return
		_shake()
		if _feels_the_wind():
			solid.sleeping = false
		if solid.sleeping:
			thrown_by = null
			_go_along()
			return
	if not is_mine:
		_calm += delta
		if ride == null and _calm > CALM:
			_doze()
			return
	super(delta)
	if not is_mine:
		return
	_come_to_rest(delta)
	if def.drag > 0.0:
		_blow(delta)
	if contents != null:
		contents.step(delta)
	_mind_the_people(delta)
	_speed = solid.linear_velocity
	if thrown_by != null:
		Socket.catch(self)


## On the ground only: on a Ride everything it does is felt.
func _come_to_rest(delta: float) -> void:
	if ride != null or not holders.is_empty() or solid.linear_velocity.length_squared() > TUNING.creeps * TUNING.creeps:
		_creeps = 0.0
		return
	_creeps += delta
	if _creeps > TUNING.creeps_for * (TUNING.lays_sooner if ground != null else 1.0):
		_creeps = 0.0
		solid.linear_velocity = Vector3.ZERO
		solid.angular_velocity = Vector3.ZERO
		solid.sleeping = true
		if ground != null and kept_by == null and is_free():
			_doze()                     # (on things that are awake themselves its body would never sleep: it lies down now)


## At rest on what goes: no physics, only where it is.
func _go_along() -> void:
	_before = _now
	global_transform = _really()


func _process(delta: float) -> void:
	if held_by == null and visible:
		super(delta)


## Fast enough to move it: then it can't sleep.
func _feels_the_wind() -> bool:
	var fast := ride.velocity.length()
	return def.drag * fast * fast > def.friction * def.mass * 7.0


## The air is still in the world, so on a Ride it goes past.
func _blow(delta: float) -> void:
	var past := -true_velocity()
	var fast := past.length()
	if fast > 2.0:
		var push := (past * fast * def.drag).limit_length(def.mass * 60.0)
		solid.apply_central_force(frame().basis.inverse() * push)


# --- Hitting things ----------------------------------------------------------------------------------------------------------------

## On every machine: its speed changes at once when it hits something.
func _sound(delta: float) -> void:
	_heard -= delta
	_unheard -= delta
	var velocity := (_now.origin - _before.origin) / maxf(delta, 0.001)
	var jolt := (velocity - _was).length()
	_was = velocity
	if jolt < TUNING.heard_from or _unheard > 0.0:
		return
	if is_mine and thrown_by == null:            # (what a thrown thing sends flying is its thrower's doing, too)
		thrown_by = Things.here(self).culprit(self)
	if is_mine and def.breaks_at > 0.0 and jolt > def.breaks_at:
		Things.here(self).break_up(self)
	if _heard > 0.0:
		return
	_heard = TUNING.quiet
	var much := clampf(jolt / TUNING.loud, 0.1, 1.0)
	Audio.knock(def.made_of(), global_position, much)
	rattle()
	impact.emit(much, def.stuff)
	if jolt > TUNING.sheds_from:
		ThingBurst.at(self, middle(), def.stuff, much)


## Somebody is in its way, on whatever he rides: two who ride on different things don't touch each other's bodies, and
## people go through what is small. So it looks for itself.
func _mind_the_people(delta: float) -> void:
	for id: int in _spared.keys():
		_spared[id] -= delta
		if _spared[id] <= 0.0:
			_spared.erase(id)
	if _speed.length_squared() < TUNING.hits_from * TUNING.hits_from:
		return
	var goes := frame().basis * _speed
	var world := goes + (ride.velocity_at(place().origin) if ride != null else Vector3.ZERO)
	for player: Player in Player.everyone:
		if player == thrown_by or player.seat != null or _spared.has(player.authority):
			continue
		var feet := player.place().origin
		var here := middle()
		if feet.distance_squared_to(here) > 9.0:
			continue
		var tall := player.body_height()
		var on_him := Vector3(feet.x, clampf(here.y, feet.y + 0.1, feet.y + tall - 0.1), feet.z)
		var ahead := (world - player.true_velocity()) * delta
		if minf(distance_to(on_him), distance_to(on_him - ahead)) > player.tuning.radius + TUNING.skin:
			continue
		var way := (on_him - here).normalized()
		var closing := minf((goes if player.ride == ride else world).dot(way), (world - player.true_velocity()).dot(way))
		if closing < TUNING.hits_from:
			continue
		_spared[player.authority] = TUNING.spares
		Hits.strike(player, (way + goes.normalized()).normalized() * closing * maxf(def.mass, def.hits_like), thrown_by)
		var own := frame().basis.inverse() * way
		solid.linear_velocity = _speed - own * _speed.dot(own) * (1.0 + TUNING.back)
		if def.breaks_at > 0.0 and closing > def.breaks_at:
			Things.here(self).break_up(self)


# --- The network ---------------------------------------------------------------------------------------------------------------------

func net_state() -> Array:
	var state := super()
	if contents != null:
		state.append(contents.left)
		state.append(contents.running)
	if lid != null:
		state.append(lid.is_open)
	return state


func net_apply(state: Array) -> void:
	if contents != null:
		contents.hear(state[4], state[5])
	if lid != null:
		lid.show_open(state[-1])
	if held_by == null and kept_by == null and visible:
		super(state)
		_wake()
