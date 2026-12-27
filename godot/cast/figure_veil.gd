class_name FigureVeil
extends RefCounted
## Whoever looks at him never looks out of the middle of him: where his trunk or his head comes over the camera, he turns
## see-through, and is gone before the camera is inside. His shadow stays, and everybody else sees him as he is.

const GHOST := preload("res://look/shaders/ghost.gdshader")
const FROM := 0.15                  ## metres from him to the camera: nearer, he begins to fade
const GONE := 0.05                  ## and is gone
const FADES := 8.0                  ## a second
const FAR := 2.5                    ## metres: not looked at beyond that
const CROWN := 0.08                 ## metres over his eyes the middle of the top of his head is
const TRUNK: Array[int] = [FigureBones.PELVIS, FigureBones.CHEST, FigureBones.HEAD]

var there := 1.0                    ## 1: as he is; 0: gone

var _figure: Figure
var _pale: Array[ShaderMaterial] = []


func _init(figure: Figure) -> void:
	_figure = figure


## Every picture, after his bones.
func step(parts: Dictionary[StringName, GeometryInstance3D], delta: float) -> void:
	var camera := _figure.get_viewport().get_camera_3d() if _figure.is_inside_tree() else null
	var want := 1.0
	if camera != null and camera.global_position.distance_squared_to(_figure.global_position) < FAR * FAR:
		want = clampf((away(camera.global_position) - GONE) / (FROM - GONE), 0.0, 1.0)
	if want == there:
		return
	var was := there
	there = move_toward(there, want, FADES * delta)
	if was == 1.0:
		_turn_pale(parts)
	if there == 1.0:
		_turn_back(parts)
	else:
		for material: ShaderMaterial in _pale:
			material.set_shader_parameter(&"there", there)


## Metres from there to his skin; less than 0 inside him.
func away(from: Vector3) -> float:
	var skeleton := _figure.bones.skeleton.global_transform
	var girth := Figure.TUNING.girth
	var hips := skeleton * _figure.bones.pose_of(TRUNK[0]).origin
	var chest := skeleton * _figure.bones.pose_of(TRUNK[1]).origin
	var head := skeleton * _figure.bones.pose_of(TRUNK[2])
	var crown := head * Vector3(0.0, Figure.TUNING.eye_height + CROWN - _figure.bones.rest[TRUNK[2]].y, 0.0)
	var least := from.distance_to(Geometry3D.get_closest_point_to_segment(from, hips, chest)) - girth.x * _figure.size
	least = minf(least, from.distance_to(Geometry3D.get_closest_point_to_segment(from, chest, head.origin)) - girth.y * _figure.size)
	return minf(least, from.distance_to(Geometry3D.get_closest_point_to_segment(from, head.origin, crown)) - girth.z * _figure.size)


## Before his clothes change: what he wears then gets its own.
func drop(parts: Dictionary[StringName, GeometryInstance3D]) -> void:
	if there < 1.0:
		there = 1.0
		_turn_back(parts)


func _turn_pale(parts: Dictionary[StringName, GeometryInstance3D]) -> void:
	for part: GeometryInstance3D in parts.values():
		var mesh := part as MeshInstance3D
		if not mesh.visible:
			continue
		for i in mesh.mesh.get_surface_count():
			var pale := mesh.get_active_material(i).duplicate() as ShaderMaterial
			pale.shader = GHOST                 # (it takes the same numbers)
			mesh.set_surface_override_material(i, pale)
			_pale.append(pale)


func _turn_back(parts: Dictionary[StringName, GeometryInstance3D]) -> void:
	_pale.clear()
	for part: GeometryInstance3D in parts.values():
		var mesh := part as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, null)


## One of him as he is when see-through, to be drawn once while the place loads: or the first time would be felt as a jerk.
static func sample() -> Node3D:
	var figure := Figure.create(Outfit.for_slot(0))
	figure.veil.there = 0.5
	figure.veil._turn_pale(figure._parts)
	return figure
