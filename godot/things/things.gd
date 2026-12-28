class_name Things
extends Node
## Whoever makes and takes away things while playing: one node called "Things" in every place, on every machine.
##   Things.here(self).put_out(&"beer", at, velocity)     host; every machine has it then, under the same name
##   Things.here(self).take_away(thing)
## Late joiners are told what came and went.

signal used_up(thing: Thing, by: Player)     ## host: somebody took a bite or a gulp of it, or swallowed it (thing.def.food). The rules say what that does
signal cash_found(amount: int, by: Player)   ## host: somebody picked up money. It is gone right after
signal broke(thing: Thing, by: Player)       ## host: by: who threw it, or threw what broke it, or null. It is gone right after

const SCENE := preload("res://things/thing.tscn")
const LOOT: LootTable = preload("res://things/loot.tres")      ## what lies at a find
const KICKS_EVERY := 6               ## steps

static var _now: Things = null

var _count := 0
var _gone: Array[NodePath] = []      ## of those that came with the place
var _steps := 0
var _kicked: Dictionary[int, int] = {}


static func here(from: Node) -> Things:
	if not is_instance_valid(_now):
		push_error("%s needs a Things node in its place" % from.name)
	return _now


func _enter_tree() -> void:
	_now = self


func _exit_tree() -> void:
	if _now == self:
		_now = null


func _ready() -> void:
	Net.player_ready.connect(_tell_newcomer)


## Host. at: in the world, or seen from the Ride it is put on.
func put_out(kind: StringName, at: Transform3D, velocity := Vector3.ZERO, on: Ride = null) -> Thing:
	_count += 1
	var called := "%s_%d" % [kind, _count]
	Net.tell_all(self, &"add", [String(kind), called, at, velocity, on.number if on != null else 0])
	return get_node(called) as Thing


## Host.
func take_away(thing: Thing) -> void:
	if thing.is_queued_for_deletion():
		return
	if thing.get_parent() != self:
		_gone.append(thing.get_path())
	Net.tell_all(self, &"remove", [thing])


## Host: one of what is in it, out of its mouth, this much faster than it goes itself. Null: there is none left.
func take_out(box: Thing, faster := Vector3.ZERO) -> Thing:
	if box.def.gives == &"" or box.contents.left < 1.0:
		return null
	box.contents.take(1.0)
	var room := HoldPose.box(box.solid)
	var mouth := Vector3(room.get_center().x, room.end.y + 0.02, room.get_center().z)
	return put_out(box.def.gives, box.in_frame().translated_local(mouth).orthonormalized(), box.solid.linear_velocity + faster, box.ride)


## Host: he takes one bite or gulp of what he holds. With the last, a bottle stays in his hand, empty; food is gone.
func consume(thing: Thing, by: Player) -> void:
	if thing.is_queued_for_deletion():
		return
	var inside := thing.contents
	if inside != null:
		inside.take(thing.def.gulp if thing.def.gulp > 0.0 else inside.left)
	Net.tell_all(self, &"bite", [thing, by])
	used_up.emit(thing, by)
	if thing.def.work != ThingDef.Work.DRINK and (inside == null or inside.is_empty()):
		take_away(thing)


## Host: money he picked up is the crew's.
func pocket(thing: Thing, by: Player) -> void:
	if thing.is_queued_for_deletion():
		return
	cash_found.emit(thing.def.money, by)
	take_away(thing)


## Host: in pieces, where it is and as fast as it goes.
func break_up(thing: Thing) -> void:
	if thing.is_queued_for_deletion() or not thing.def.breaks_at > 0.0:
		return
	broke.emit(thing, culprit(thing))
	Net.tell_all(self, &"burst", [thing.middle(), int(thing.def.stuff), thing])
	var many := thing.def.breaks_into.size()
	for i in many:
		var way := Vector3(cos(TAU * i / many), 0.6, sin(TAU * i / many)) * Thing.TUNING.bursts
		var part := put_out(thing.def.breaks_into[i], thing.in_frame().translated(way * 0.06 + Vector3.UP * 0.05), thing.solid.linear_velocity * 0.5 + way, thing.ride)
		part.solid.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	while thing.contents != null and take_out(thing, Vector3(randf_range(-1, 1), randf_range(0.2, 1), randf_range(-1, 1)) * Thing.TUNING.bursts) != null:
		pass
	take_away(thing)


## Who threw it, or threw what hit it: a rock that breaks a bottle is its thrower's doing. Null: nobody.
func culprit(thing: Thing) -> Player:
	if thing.thrown_by != null:
		return thing.thrown_by
	var at := thing.middle()
	for other: Thing in Thing.all:
		if other != thing and other.thrown_by != null and other.ride == thing.ride and other.distance_to(at) < Thing.TUNING.blamed_within:
			return other.thrown_by
	return null


# --- On every machine ---------------------------------------------------------------------------------------------------------

func add(kind: String, called: String, at: Transform3D, velocity: Vector3, on: int) -> void:
	if has_node(called):
		return
	var thing := SCENE.instantiate() as Thing
	thing.kind = StringName(kind)
	thing.name = called
	add_child(thing)
	if on != 0 and Ride.numbered(on) != null:
		thing.put_on(Ride.numbered(on), at)
	else:
		thing.put_at(at)
	thing.look.global_transform = thing.global_transform      # (whoever takes it at once sees it come from there)
	if thing.is_mine:
		thing.fly(velocity, Vector3.ZERO, null)


func remove(thing: Thing) -> void:
	if thing == null:
		return
	for player: Player in Player.everyone:
		var hands := Hands.of(player)
		if hands != null:
			hands.forget(thing)
	thing.leave_socket()
	thing.hide()
	thing.look.hide()
	thing.queue_free()


## He took a bite or a gulp: crumbs or drops at his mouth. (How much is left of it reaches every machine with its state.)
func bite(thing: Thing, by: Player) -> void:
	if thing == null or by == null:
		return
	var drinks := thing.def.work == ThingDef.Work.DRINK
	ThingBurst.at(self, by.eyes() + by.facing() * 0.22 + Vector3.DOWN * 0.12, ThingDef.Stuff.LIQUID if drinks else thing.def.stuff, Thing.TUNING.crumbs)
	if drinks and thing.def.gulp > 0.0:          # (a bottle in one go and food are heard already: the sound's wiring)
		Audio.play(&"gulp", by.eyes())


func burst(at: Vector3, stuff: int, thing: Thing) -> void:
	if thing != null and thing.def.remains != null:
		ThingRemains.leave(thing)
	ThingBurst.at(self, at, stuff as ThingDef.Stuff, 1.0)
	Audio.break_up(ThingDef.name_of(stuff as ThingDef.Stuff), at)


func remove_by_path(paths: Array) -> void:
	for path: String in paths:
		remove(get_node_or_null(NodePath(path)) as Thing)


func _tell_newcomer(id: int) -> void:
	if not Net.is_host():
		return
	Net.tell(id, self, &"remove_by_path", [_gone.map(func(path: NodePath) -> String: return String(path))])
	for thing: Thing in Thing.all:
		if thing.get_parent() == self and not thing.is_queued_for_deletion():
			Net.tell(id, self, &"add", [String(thing.kind), String(thing.name), thing.in_frame(), Vector3.ZERO, thing.ride.number if thing.ride != null else 0])
	for thing: Thing in Thing.all:
		if thing.lid != null:
			thing.lid.tell_newcomer(id)


# --- Kicking ----------------------------------------------------------------------------------------------------------------------

## Host: people go through small things, and take them along.
func _physics_process(_delta: float) -> void:
	_steps += 1
	if not Net.is_host() or _steps % KICKS_EVERY != 0:
		return
	var tuning := Thing.TUNING
	for player: Player in Player.everyone:
		var speed := Vector3(player.velocity.x, 0.0, player.velocity.z)
		if player.down or player.seat != null or speed.length() < tuning.kick_from:
			continue
		var feet := player.in_frame().origin
		for thing: Thing in Thing.all:
			if thing.ride != player.ride or not thing.def.is_small() or not thing.is_free() or thing.solid.freeze:
				continue
			var off := thing.in_frame().origin - feet
			var flat := Vector3(off.x, 0.0, off.z)
			if absf(off.y) > 0.4 or flat.length() > player.tuning.radius + 0.12 or flat.dot(speed) < 0.0 or _kicked.get(thing.get_instance_id(), -99) > _steps - 40:
				continue
			_kicked[thing.get_instance_id()] = _steps
			var light := clampf(sqrt(tuning.kick_mass / thing.def.mass), 0.5, 1.4)
			var way := (speed.normalized() * 0.6 + flat.normalized() * 0.4).normalized()
			thing.fly(way * speed.length() * tuning.kick * light + Vector3.UP * tuning.kick_up * light, Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)), player)
