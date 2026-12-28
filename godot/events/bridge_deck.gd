class_name BridgeDeck
extends Node3D
## What is solid of the bridge: a box for every row of planks, in one body for each bay so that it can sway, the low logs
## along its edges, and the hand ropes, which only stop people and can be held (HandRail). The gates stand still.
## Each row lies as its plank does in the plan (lay): a little over or under the curve, and tilted. That is all its roughness:
## a wheel is really thrown by it, and what that does to riders and ropes is the ride's business.

const BAYS := 24
const PER_BAY := BridgePlan.ROWS / BAYS
const WIDE := 3.5
const DEEP := 0.3                           ## (more than a plank: nothing gets stuck in it)
const LOG_X := 1.675
const LOG_HIGH := 0.06                      ## what is solid of a low log: a rumble under a wheel at the edge. (As high as it is drawn, the truck's side steps, 3.18 m wide, sat down on them where the road tips onto the bridge)
const ROPE_X := 1.92
const ROPE_FROM := 0.35
const ROPE_TO := 1.0
const SINKS := 0.06                         ## the planks lie level with the road's surface
const POST_X := 2.12
const BEAM := Vector3(5.1, 0.72, 0.46)
const BEAM_AT := Vector3(0.0, 3.98, 16.92)

var _bodies: Array[AnimatableBody3D] = []
var _ropes: Array[AnimatableBody3D] = []
var _rows: Array[CollisionShape3D] = []
var _logs: Array[CollisionShape3D] = []    ## two a bay
var _open := PackedInt32Array()             ## rows that are gone, by bay


func _init() -> void:
	name = "Deck"
	for bay in BAYS:
		var body := _body(Layers.WORLD)
		var ropes := _body(Layers.PEOPLE_ONLY)
		ropes.add_to_group(HandRail.GROUP)
		body.name = "Bay%d" % bay
		ropes.name = "Ropes%d" % bay         # (the same path on every machine: friends see his hand on it)
		_bodies.append(body)
		_ropes.append(ropes)
		_open.append(0)
		for i in PER_BAY:
			var z := BridgePlan.row_z(bay * PER_BAY + i)
			_rows.append(_box(body, Vector3(WIDE, DEEP, BridgePlan.PITCH + 0.03), _on_deck(0.0, -DEEP * 0.5, z)))
		var middle := BridgePlan.row_z(bay * PER_BAY) + BridgePlan.PITCH * (PER_BAY - 1) * 0.5
		for side: float in [-1.0, 1.0]:
			_logs.append(_box(body, Vector3(0.2, LOG_HIGH, BridgePlan.PITCH * PER_BAY), _on_deck(side * LOG_X, LOG_HIGH * 0.5, middle)))
			_box(ropes, Vector3(0.06, ROPE_TO - ROPE_FROM, BridgePlan.PITCH * PER_BAY), _on_deck(side * ROPE_X, (ROPE_FROM + ROPE_TO) * 0.5, middle))
	var gates := StaticBody3D.new()
	gates.name = "Gates"
	gates.collision_layer = Layers.WORLD
	gates.collision_mask = 0
	add_child(gates)
	for end: float in [-1.0, 1.0]:
		_box(gates, BEAM, Transform3D(Basis.IDENTITY, BEAM_AT * Vector3(1.0, 1.0, end)))
		for side: float in [-1.0, 1.0]:
			_box(gates, Vector3(0.4, 5.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(side * POST_X, 2.4, end * 16.75)))
			_box(gates, Vector3(1.0, 1.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(side * 2.75, 0.3, end * 22.5)))


## The rows lie as their planks are drawn: as high under the middle of the road, with the plank's own tilt, never turned, and
## as long as ever, so that they still touch and a wheel's one ray always finds one.
func lay(plan: BridgePlan) -> void:
	var rows := plan.rows()
	for row in rows.size():
		if rows[row].is_empty():
			continue
		var plank := plan.place(rows[row][0])
		var up := plank.basis.y.normalized()
		if up.y < 0.5:
			continue
		var z := BridgePlan.row_z(row)
		var top := plank.origin.y + (BridgePlan.THICK + up.x * plank.origin.x - up.z * (z - plank.origin.z)) / up.y
		var side := Vector3(up.y, -up.x, 0.0).normalized()
		_rows[row].transform = Transform3D(Basis(side, up, side.cross(up)), Vector3(0.0, top - SINKS, z) - up * DEEP * 0.5)


## How far the top of a row lies over the curve, under the middle of the road: for whoever wants to know how rough it is.
func lift(row: int) -> float:
	var at := _rows[row].transform
	return (at.origin + at.basis.y * DEEP * 0.5).y - (BridgePlan.height(BridgePlan.row_z(row)) + BridgePlan.THICK - SINKS)


## It leans over by so many radians in its middle, and less towards its ends.
func lean(angle: float) -> void:
	for bay in BAYS:
		var z := BridgePlan.row_z(bay * PER_BAY) + BridgePlan.PITCH * (PER_BAY - 1) * 0.5
		var there := Transform3D(Basis(Vector3.BACK, angle * BridgePlan.hang(z)), Vector3.ZERO)
		_bodies[bay].transform = there
		_ropes[bay].transform = there


## A bay that has lost half its planks carries nothing on its logs either: a rig whose wheels are through does not slide
## over the hole on its belly.
func open(row: int) -> void:
	if _rows[row].disabled:
		return
	_rows[row].set_deferred(&"disabled", true)
	var bay := row / PER_BAY
	_open[bay] += 1
	if _open[bay] == PER_BAY / 2:
		for side in 2:
			_logs[bay * 2 + side].set_deferred(&"disabled", true)


func is_open(row: int) -> bool:
	return _rows[row].disabled


func _on_deck(x: float, over: float, z: float) -> Transform3D:
	var slope := atan(8.0 * BridgePlan.DIP * z / (BridgePlan.SPAN * BridgePlan.SPAN))
	var basis := Basis(Vector3.RIGHT, -slope)
	return Transform3D(basis, Vector3(x, BridgePlan.height(z) + BridgePlan.THICK - SINKS, z) + basis.y * over)


func _body(layer: int) -> AnimatableBody3D:
	var out := AnimatableBody3D.new()
	out.sync_to_physics = false
	out.collision_layer = layer
	out.collision_mask = 0
	add_child(out)
	return out


func _box(body: Node3D, size: Vector3, at: Transform3D) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var out := CollisionShape3D.new()
	out.shape = box
	out.transform = at
	body.add_child(out)
	return out
