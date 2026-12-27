class_name BridgeLook
extends Node3D
## What is seen of the bridge: every kind of part is one multimesh, so 400 of them are twenty draws. A plank that breaks
## leaves its multimesh and falls as two halves. The gates and the piled rock stand still, the rest leans with the deck.

const KIT: PackedScene = preload("res://events/look/bridge_kit.glb")
const STILL: Array[String] = ["gate", "gate_beam", "anchor", "abutment", "sign"]
const SEEN := 700.0                         ## metres
const SMALL_SEEN := 160.0
const SMALL: Array[String] = ["knot", "rope", "rope_end"]
const SIGN_AT := Vector3(4.3, 0.0, -43.0)   ## on the driver's side and early: by the bridge a pillar of the cab hides it
const FALLS := 3.2                          ## seconds until a half is out of sight
const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

class Half:
	var node: MeshInstance3D
	var speed: Vector3
	var turns: Vector3
	var left := FALLS

var _plan: BridgePlan
var _sets: Dictionary[String, MultiMesh] = {}
var _numbers := PackedInt32Array()          ## of each part in its multimesh; -1: it is gone, or stands still
var _angle := 0.0
var _halves: Array[Half] = []
var _meshes: Dictionary[String, Mesh] = {}


func setup(plan: BridgePlan, land_at_sign: float) -> void:
	name = "Look"
	_plan = plan
	var kit := KIT.instantiate()
	for part: Node in kit.get_children():
		_meshes[String(part.name)] = (part as MeshInstance3D).mesh
	kit.free()
	var many: Dictionary[String, int] = {}
	for i in plan.size():
		var part := plan.parts[i]
		many[part] = many.get(part, 0) + 1
	for part: String in many:
		if part not in STILL:
			var set_ := MultiMesh.new()
			set_.transform_format = MultiMesh.TRANSFORM_3D
			set_.mesh = _meshes[part]
			set_.instance_count = many[part]
			_sets[part] = set_
			var node := MultiMeshInstance3D.new()
			node.name = part
			node.multimesh = set_
			node.visibility_range_end = SMALL_SEEN if part in SMALL else SEEN
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if part in SMALL else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.custom_aabb = AABB(Vector3(-4.0, -4.0, -23.0), Vector3(8.0, 10.0, 46.0))
			add_child(node)
	many.clear()
	for i in plan.size():
		var part := plan.parts[i]
		_numbers.append(-1 if part in STILL else many.get(part, 0))
		many[part] = many.get(part, 0) + 1
		if part in STILL:
			var node := _model(part, plan.place(i))
			if part == "sign":
				node.position = SIGN_AT + Vector3.UP * land_at_sign
				node.rotation.y += deg_to_rad(8.0)
	lean(0.0)
	set_process(false)


func lean(angle: float) -> void:
	_angle = angle
	for i in _plan.size():
		if _numbers[i] >= 0:
			_sets[_plan.parts[i]].set_instance_transform(_numbers[i], _where(i))


func _where(i: int) -> Transform3D:
	var at := _plan.place(i)
	at.origin.y -= BridgeDeck.SINKS
	return Transform3D(Basis(Vector3.BACK, _angle * BridgePlan.hang(at.origin.z)), Vector3.ZERO) * at


## A plank falls, in halves. quietly: it had fallen before we came.
func drop(i: int, quietly: bool) -> void:
	if _numbers[i] < 0:
		return
	var at := _where(i)
	_sets[_plan.parts[i]].set_instance_transform(_numbers[i], GONE)
	_numbers[i] = -1
	if quietly:
		return
	for part: String in ["plank_half_l", "plank_half_r"]:
		var half := Half.new()
		half.node = _model(part, at)
		half.speed = Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.4), randf_range(-0.6, 0.6))
		half.turns = Vector3(randf_range(-2.5, 2.5), randf_range(-0.6, 0.6), randf_range(1.0, 2.6) * (1.0 if part == "plank_half_l" else -1.0))
		_halves.append(half)
	set_process(true)


func _process(delta: float) -> void:
	for half: Half in _halves:
		half.left -= delta
		half.speed.y -= 9.8 * delta
		half.node.position += half.speed * delta
		half.node.basis = Basis.from_euler(half.turns * delta) * half.node.basis
		if half.left <= 0.0:
			half.node.queue_free()
	_halves = _halves.filter(func(half: Half) -> bool: return half.left > 0.0)
	if _halves.is_empty():
		set_process(false)


func _model(part: String, at: Transform3D) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = _meshes[part]
	out.transform = at
	out.visibility_range_end = SEEN
	add_child(out)
	return out
