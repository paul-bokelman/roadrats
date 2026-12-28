class_name RidePart
extends Marker3D
## One part of a Ride that can come off: a node under its "Parts", named as the part is called (wheel_fl, hood), standing
## where the part is. Off, it is a Thing of its `kind` lying about, and the Socket here takes it back. Only RideParts
## changes it.

@export var kind := &"part_wheel"               ## the Thing it is when it is off
@export var also_fits: Array[StringName] = []   ## what else goes on in its place (the spare, the other door)
@export var shows: Array[StringName] = []       ## the nodes of the model that are it
@export var solid: Array[CollisionShape3D] = [] ## what is solid of it, on the Ride
@export var wheels: Array[int] = []             ## the wheels it is, as Ride.wheel_middles counts them
@export var holds := 1.0                        ## how well it is bolted on: 2 takes twice the blow

var is_on := true
var loose := 0.0                                ## 0 tight to 1 about to go: true on every machine, in tenths
var socket := Socket.new()

var _ride: Ride
var _nodes: Array[Node3D] = []
var _rest: Array[Basis] = []


func setup(ride: Ride) -> void:
	_ride = ride
	for called: StringName in shows:
		var node := ride.look.find_child(called, true, false) as Node3D
		if node != null:
			_nodes.append(node)
			_rest.append(node.basis)
	socket.name = "Socket"
	socket.takes.assign([kind] + also_fits)
	socket.prompt = "Put it back on"
	socket.reach = 2.6
	socket.wide = 0.6
	socket.enabled = false
	add_child(socket)


## Whether the model has every node that is this part.
func is_drawn() -> bool:
	return _nodes.size() == shows.size()


## On or off, as it is seen, felt and rolled on.
func put(on: bool) -> void:
	is_on = on
	loose = 0.0
	socket.enabled = not on
	for i in _nodes.size():
		_nodes[i].visible = on
		if wheels.is_empty():
			_nodes[i].basis = _rest[i]
	for shape: CollisionShape3D in solid:
		shape.set_deferred(&"disabled", not on)
		for copy: CollisionShape3D in _ride.copies_of(shape):
			copy.set_deferred(&"disabled", not on)
	for i: int in wheels:
		_ride.wheels.wheels[i].gone = not on
		_ride.wheels.wheels[i].wobble = 0.0


## Where the Thing it becomes lies at this moment, in the world: the model's own node, or this place.
func thing_place() -> Transform3D:
	if _nodes.is_empty():
		return global_transform
	var node := _nodes[0]
	var at := node.global_transform.orthonormalized()
	return Transform3D(at.basis, at * PartLook.foot_of(node))


## It shakes as loose as it is. shake: -1 to 1, twice.
func wobble(shake: Vector2, most: float) -> void:
	for i: int in wheels:
		_ride.wheels.wheels[i].wobble = loose * most * 2.0
	if wheels.is_empty():
		for i in _nodes.size():
			_nodes[i].basis = _rest[i] * Basis.from_euler(Vector3(shake.x, shake.y, 0.0) * loose * most)
