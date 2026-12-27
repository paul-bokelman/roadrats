class_name RideDoor
extends CollisionShape3D
## A door in a Ride: one of its shapes, which swings about an upright hinge. Whoever uses it (its Interactable) opens or
## shuts it, and the other leaf of the pair with it. The host decides. It is solid where it ends up from the first moment;
## what is seen swings there (RideLook).

signal swung(open: bool)                ## on every machine

@export var use: Interactable
@export var hinge := Vector3.ZERO       ## seen from its middle, when shut
@export var opens := 105.0              ## degrees; minus: the other way round
@export var pair: RideDoor
@export var is_open := false

var copies: Array[CollisionShape3D] = []    ## on the still copies (Deck)

var _shut := Transform3D.IDENTITY


func _ready() -> void:
	_shut = transform
	use.used.connect(func(_by: Node) -> void: _on_used())
	Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"set_open", [is_open]))
	set_open.call_deferred(is_open)


func _on_used() -> void:
	var to := not is_open
	Net.tell_all(self, &"set_open", [to])
	if pair != null:
		Net.tell_all(pair, &"set_open", [to])


## On every machine.
func set_open(open: bool) -> void:
	var turns := open != is_open
	is_open = open
	use.prompt = "Shut" if open else "Open"
	transform = turned(1.0 if open else 0.0)
	for copy: CollisionShape3D in copies:
		copy.transform = transform
	if turns:
		swung.emit(open)


## Its place when it is this far open, 0 to 1.
func turned(part: float) -> Transform3D:
	var about := _shut * hinge
	var turn := Basis(Vector3.UP, deg_to_rad(opens) * part)
	return Transform3D(turn * _shut.basis, about + turn * (_shut.origin - about))
