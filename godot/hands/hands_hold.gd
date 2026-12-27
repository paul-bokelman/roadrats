class_name HandsHold
extends RefCounted
## What one has in one hand, or in both, alone. It is fixed to his view, out of physics' reach, so nothing tugs it about: on
## every machine its place comes from who holds it, how he looks and how it sits in his hands (HoldGrip). It is there at once
## when he picks it up, and close to a wall he draws it in.

const POP_SECONDS := 0.13           ## from where it lay into his hands
const SEATED_POP := 0.55            ## in the cab one sees his hand go there and come back with it
const SPARE := 0.05                 ## metres he keeps between it and a wall
const WALLS := Layers.WORLD | Layers.TRUCK

var thing: Thing = null
var grip: HoldGrip = null
var side := 1.0
var swung := 0.0                    ## HandsMotion: how far he swings it, -1 to 1

var _hands: Hands
var _from := Transform3D.IDENTITY   ## where it lay, as drawn, seen from what he stands on
var _since := 0.0
var _pops := POP_SECONDS
var _near := 0.0                    ## 0: held out, 1: drawn in as far as it goes
var _sip := 0.0
var _tips := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _shape := PhysicsShapeQueryParameters3D.new()


func _init(hands: Hands, which: float) -> void:
	_hands = hands
	side = which
	_ray.collision_mask = WALLS


func take(what: Thing) -> void:
	thing = what
	grip = HoldGrip.of(what, side)
	_since = 0.0
	_pops = POP_SECONDS if _hands.player.seat == null else SEATED_POP
	_near = 0.0
	_from = _frame_shown().affine_inverse() * what.look.global_transform
	what.enter_hand(_hands)


func clear() -> void:
	thing = null
	grip = null
	swung = 0.0
	_sip = 0.0
	_tips = 0.0


## 0 to 1: it is at his mouth.
func sips() -> float:
	return _sip


func use(how: ThingDef.Work, delta: float) -> void:
	_sip = move_toward(_sip, 1.0 if how in [ThingDef.Work.DRINK, ThingDef.Work.EAT, ThingDef.Work.SWALLOW] else 0.0, delta / 0.28)
	_tips = move_toward(_tips, 1.0 if how == ThingDef.Work.POUR else 0.0, delta / 0.35)


## Every step: where it really is.
func step(delta: float) -> void:
	_since += delta
	if _hands.player.local != null:
		_feel_walls(delta)
	thing.in_hand_at(_hands.player.ride, _hands.view() * in_view())


func in_view() -> Transform3D:
	var in_hand := grip.drawn(_hands.wind if _hands.main() == self and thing.def.work != ThingDef.Work.SWING else 0.0, _sip, smoothstep(0.0, 1.0, _tips), swung)
	if grip.one:                            # (as big as he is: it stays its size, his arm doesn't)
		in_hand.origin += in_hand * grip.palm(side).at * (_hands.player.size - 1.0)
	if _near <= 0.001:
		return in_hand
	var much := smoothstep(0.0, 1.0, _near)
	if grip.one:
		return in_hand.translated(Vector3(0.0, -0.05, minf(0.22, grip.far * 0.3)) * much)
	return in_hand.translated(Vector3(0.0, -0.12, minf(0.40, grip.far * 0.35)) * much)


## Every picture. view: his eyes as drawn. Returns where it is drawn now.
func show(view: Transform3D, sway: Transform3D) -> Transform3D:
	var to := view * sway * in_view()
	if _since < _pops:
		var much := 1.0 - pow(1.0 - _since / _pops, 2.0) if _hands.player.seat == null else smoothstep(0.4, 1.0, _since / _pops)
		to = (_frame_shown() * _from).orthonormalized().interpolate_with(to.orthonormalized(), much)
	thing.look.global_transform = to
	return to


func _frame_shown() -> Transform3D:
	return _hands.player.ride.shown_transform() if _hands.player.ride != null else Transform3D.IDENTITY


## Metres before his eyes that are free, where the thing is.
func _feel_walls(delta: float) -> void:
	var from := _hands.player.eyes()
	var way := _hands.player.facing()
	var far := grip.far + SPARE
	var hit := _wall(from, from + way * far)
	var want := 0.0 if hit.is_empty() else clampf((far - from.distance_to(hit["position"] as Vector3)) / maxf(0.24, grip.far * 0.5), 0.0, 1.0)
	_near = lerpf(_near, want, 1.0 - exp(-14.0 * delta))


func _wall(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return _hands.player.get_world_3d().direct_space_state.intersect_ray(_ray)


## Host: where it goes back into the world, seen from what he stands on: on his side of any wall, and in none.
func clear_place() -> Transform3D:
	var at := _hands.view() * in_view()
	var frame := _hands.player.frame()
	var eyes := _hands.view().origin
	var middle := at * HoldPose.box(thing.solid).get_center()
	var back := (eyes - middle).normalized()
	var hit := _wall(frame * eyes, frame * middle)
	if not hit.is_empty():
		at.origin += back * ((frame * middle).distance_to(hit["position"] as Vector3) + 0.12)
	for lift: float in [0.0, 0.25, 0.5]:
		for i in 9:
			var there := at.translated(Vector3(back.x, 0.0, back.z) * 0.1 * i + Vector3.UP * lift)
			if not _is_in_something(there):
				return there
	return at


func _is_in_something(at: Transform3D) -> bool:
	var ride := _hands.player.ride
	if ride != null:
		at.origin += Deck.origin_of(ride)
	_shape.collision_mask = Layers.WORLD | Layers.TRUCK | Layers.DECK
	_shape.exclude = [thing.solid.get_rid()]
	_shape.margin = -0.01                   # (lying on something is not in it)
	for part: Array in thing.solid.get_meta(&"hold_parts"):
		_shape.shape = part[4]
		_shape.transform = at * (part[0] as Transform3D)
		if not thing.get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty():
			return true
	return false


## It has just left his hands, with a wall right before him perhaps: it doesn't shove him away, and is solid to him once it is
## clear of him. (Small things never are.)
static func slip_past(thing: Thing, player: Player) -> void:
	if thing.def.is_small():
		return
	thing.let_through(player)
	var near := Player.TUNING.radius * player.size + HoldPose.box(thing.solid).size.length() * 0.5
	while true:
		await player.get_tree().physics_frame
		if not is_instance_valid(player) or not is_instance_valid(thing) or not player.is_inside_tree() or not thing.is_inside_tree():
			return
		var off := thing.middle() - player.global_position
		if Vector2(off.x, off.z).length() > near or off.y > player.body_height() + near:
			player.mover.remove_collision_exception_with(thing.solid)
			return
