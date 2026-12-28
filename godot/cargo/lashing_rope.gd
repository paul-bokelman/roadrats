class_name LashingRope
extends Node3D
## One rope of a Lashing, on every machine: from an anchor on the left of the mount up to the load, over it, and down to the
## anchor on the right. It is drawn with the mount; the runs to the anchors hang through as it works loose. Whoever looks at a
## run and uses it pulls it tight, or undoes it (Lashing.handled).

const SCENE := "res://cargo/lashing_rope.tscn"

var lashing: Lashing
var slot := 0
var loose := 0.0                    ## as everybody was told

var _left := Vector3.ZERO           ## the anchors, seen from the mount
var _right := Vector3.ZERO
var _over := PackedVector3Array()   ## where it lies on the load, seen from that, from left to right
var _shown := 0.0                   ## how loose it is drawn
var _drawn_at := Transform3D()      ## the load then, seen from the mount
var _drawn := false
var _spans: Array[Node3D] = []
var _knots: Array[Node3D] = []

@onready var _look: Node3D = $Look
@onready var _span: Node3D = $Look/Span
@onready var _knot: Node3D = $Look/Knot
@onready var _solid: StaticBody3D = $Solid
@onready var _runs: Array[CollisionShape3D] = [$Solid/RunLeft, $Solid/RunRight]
@onready var _use: Interactable = $Solid/Interactable
@onready var _place: Node3D = $Place


static func create(of: Lashing, at: int, left: Vector3, right: Vector3) -> LashingRope:
	var made := (load(SCENE) as PackedScene).instantiate() as LashingRope
	made.lashing = of
	made.slot = at
	made.name = "Rope%d" % (at + 1)
	made._left = left
	made._right = right
	return made


func _ready() -> void:
	var mount := lashing.mount
	_over = lashing.over(slot)
	remove_child(_look)                 # (what is seen of it is part of what is seen of the mount: it costs nothing while all is still)
	mount.look.add_child(_look)
	_look.transform = Transform3D.IDENTITY
	remove_child(_place)
	mount.add_child(_place)
	_solid.top_level = true
	_solid.global_transform = Transform3D(Basis.IDENTITY, Deck.origin_of(mount))
	_solid.collision_layer = Layers.THINGS
	_solid.collision_mask = 0
	_use.seen_at = _place
	_use.used.connect(func(by: Node) -> void: lashing.handled(slot, by))
	_span.hide()
	_knot.hide()
	for at: Vector3 in [_left, _right]:
		var knot := _knot.duplicate() as Node3D
		_look.add_child(knot)
		knot.position = at
		knot.show()
		_knots.append(knot)
	_shown = loose
	show_loose(loose)
	_draw()


func _exit_tree() -> void:
	for part: Node3D in [_look, _place]:
		if is_instance_valid(part):
			part.queue_free()


func show_loose(much: float) -> void:
	loose = much
	_use.prompt = "Tighten" if loose >= Lashing.TUNING.tightens_from else "Undo"


## The load, seen from the mount.
func _load_at() -> Transform3D:
	var load := lashing.load
	return load.in_frame() if load.ride == lashing.mount else lashing.mount.global_transform.affine_inverse() * load.global_transform


func _process(delta: float) -> void:
	var at := _load_at()
	if _shown == loose and at.is_equal_approx(_drawn_at):
		return
	_shown = move_toward(lerpf(_shown, loose, 1.0 - exp(-Lashing.TUNING.eases * delta)), loose, delta * 0.05)
	_draw()


## A run from an anchor to the load hangs through, and swings out, the looser it is: the points between its ends.
func _hangs(anchor: Vector3, top: Vector3) -> PackedVector3Array:
	var numbers := Lashing.TUNING
	var out := PackedVector3Array()
	for along: float in [0.25, 0.5, 0.75]:
		var point := anchor.lerp(top, along) + Vector3(signf(anchor.x) * numbers.bows, -numbers.sags, 0.0) * (4.0 * along * (1.0 - along) * pow(_shown, 0.7))      # (the first slack shows most)
		point.y = maxf(point.y, minf(anchor.y, top.y) + 0.02)      # (it lies on the deck, not under it)
		out.append(point)
	return out


func _draw() -> void:
	var at := _load_at()
	_drawn_at = at
	var first := at * _over[0]
	var last := at * _over[-1]
	var points := PackedVector3Array([_left])
	points.append_array(_hangs(_left, first))
	for point: Vector3 in _over:
		points.append(at * point)
	var down := _hangs(_right, last)
	down.reverse()
	points.append_array(down)
	points.append(_right)
	while _spans.size() < points.size() - 1:
		var span := _span.duplicate() as Node3D
		_look.add_child(span)
		span.show()
		_spans.append(span)
	for i in _spans.size():
		_spans[i].transform = _between(points[i], points[i + 1])
	if not _drawn:
		_drawn = true
		_fit_hands(first, last)


## A span of the model is a metre along its own z: stretched from one point to the next.
static func _between(from: Vector3, to: Vector3) -> Transform3D:
	var along := to - from
	if along.length() < 0.001:
		along = Vector3(0.0, 0.0, 0.001)
	var up := Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
	var side := up.cross(along).normalized()
	return Transform3D(Basis(side, along.cross(side).normalized(), along), from)


## What can be looked at and used: the two runs to the anchors, on the still copy of the mount.
func _fit_hands(first: Vector3, last: Vector3) -> void:
	var ends := [[_left, first], [_right, last]]
	for i in 2:
		var from := ends[i][0] as Vector3
		var to := ends[i][1] as Vector3
		var box := BoxShape3D.new()
		box.size = Vector3(Lashing.TUNING.grip_thick, Lashing.TUNING.grip_thick, from.distance_to(to))
		_runs[i].shape = box
		_runs[i].transform = Transform3D(_between(from, to).basis.orthonormalized(), (from + to) * 0.5)
	_place.position = (first + last) * 0.5
