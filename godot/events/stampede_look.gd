class_name StampedeLook
extends Node3D
## The cattle as they are seen: many meshes on a few skeletons that gallop out of step, so 32 of them cost six animations.
## Near ones are drawn in full, far ones with their simple mesh. The dust that hangs over them.

const NEAR: PackedScene = preload("res://events/look/cow.glb")
const FAR: PackedScene = preload("res://events/look/cow_far.glb")
const NEAR_COATS: Array[Texture2D] = [null, preload("res://events/look/cow_cream.png"), preload("res://events/look/cow_plum.png"), preload("res://events/look/cow_sand.png"),
		preload("res://events/look/cow_belt.png")]
const FAR_COATS: Array[Texture2D] = [null, preload("res://events/look/cow_cream_far.png"), preload("res://events/look/cow_plum_far.png"), preload("res://events/look/cow_sand_far.png"),
		preload("res://events/look/cow_belt_far.png")]
const WEARS: Array[int] = [0, 1, 3, 2, 4, 0, 1, 2]    ## the coat of each, by its number in the herd: rust, cream, sand, plum, belted, ...
## What each galloping skeleton does with its horns: the left one turned up so many degrees and so long, then the right one.
## (As it is made: the left sweeps up, the right is broken and hangs.) Its number in the herd picks its skeleton, so no two
## neighbours wear them alike.
const HORNS: Array[Vector4] = [Vector4(0, 1, 0, 1), Vector4(-62, 0.85, 78, 1.3), Vector4(-28, 1.15, 12, 0.42), Vector4(24, 0.7, 62, 1.0), Vector4(-80, 0.5, 40, 1.2)]
const BEATS := 5                            ## skeletons that gallop
const FULL_TO := 30.0                       ## metres
const SEEN := 420.0
const BOX := AABB(Vector3(-1.6, -0.6, -2.2), Vector3(3.2, 3.2, 4.4))
const DUST_AT: Array[int] = [1, 7, 14, 21, 28]        ## which of them it hangs behind

var _herd: Herd
var _drivers: Array[Skeleton3D] = []        ## BEATS of them, then the calves', then the one that is thrown
var _bodies: Array[Node3D] = []
var _dust: Array[DustPuff] = []
var _thrown: Array[bool] = []


func setup(herd: Herd) -> void:
	name = "Look"
	_herd = herd
	for i in BEATS:
		_drivers.append(_driver(&"gallop", float(i) / BEATS))
		_horns(_drivers[i], HORNS[i % HORNS.size()])
	_drivers.append(_driver(&"gallop", 0.3))
	_drivers.append(_driver(&"toss", 0.0))
	var calf := _drivers[BEATS]
	_bigger(calf, "head", 1.34)
	for side: String in [".L", ".R"]:
		_bigger(calf, "horn" + side, 0.16)
		_bigger(calf, "hoof" + side, 1.15)
	var near := _model(NEAR)
	var far := _model(FAR)
	for cow: Herd.Cow in herd.cattle:
		var body := Node3D.new()
		add_child(body)
		for one: MeshInstance3D in [near, far]:
			var mesh := MeshInstance3D.new()
			mesh.mesh = one.mesh
			mesh.skin = one.skin
			mesh.custom_aabb = BOX
			if one == near:
				mesh.visibility_range_end = FULL_TO
			else:
				mesh.visibility_range_begin = FULL_TO
				mesh.visibility_range_end = SEEN
			body.add_child(mesh)
			var coat := (NEAR_COATS if one == near else FAR_COATS)[WEARS[_bodies.size() % WEARS.size()]]
			for surface in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(surface, _coat(one.mesh.surface_get_material(surface) as ShaderMaterial, coat))
		_bodies.append(body)
		_thrown.append(false)
		_drive(_bodies.size() - 1)
	near.owner.free()
	far.owner.free()
	for i: int in DUST_AT:
		_dust.append(DustPuff.trail(self, 44, Vector3(4.5, 0.3, 6.0), 1.0 + 0.45 * _dust.size(), 1.0 + 0.8 * _dust.size()))     # (the highest hangs behind: a driver sees it over the bonnet)
		_dust[-1].preprocess = 2.0
		_dust[-1].emitting = true
	show_herd(0.0)


func show_herd(_delta: float) -> void:
	for i in _bodies.size():
		var cow := _herd.cattle[i]
		var basis := cow.rolled if cow.tumbles > 0.0 else Basis(Vector3.UP, cow.heading)
		var at := cow.at
		if cow.tumbles > 0.0:                    # (it turns about its middle, not its feet)
			at += Vector3.UP * 0.75 * cow.size - basis * (Vector3.UP * 0.75 * cow.size)
		else:
			var flat := Vector2(cow.goes.x, cow.goes.z).length()
			basis = basis * Basis(Vector3.RIGHT, -atan2(clampf(cow.goes.y, -3.0, 3.0), maxf(flat, 4.0)))
		_bodies[i].transform = Transform3D(basis.scaled(Vector3.ONE * cow.size), at)
		if _thrown[i] != (cow.tumbles > 0.0):
			_drive(i)
	for i in DUST_AT.size():
		var cow := _herd.cattle[mini(DUST_AT[i], _herd.cattle.size() - 1)]
		_dust[i].position = cow.at - cow.goes.limit_length(3.0)


## Whose bones it takes.
func _drive(i: int) -> void:
	var cow := _herd.cattle[i]
	_thrown[i] = cow.tumbles > 0.0
	var which := BEATS + 1 if _thrown[i] else (BEATS if cow.is_calf else i % BEATS)
	for mesh: MeshInstance3D in _bodies[i].get_children():
		mesh.skeleton = mesh.get_path_to(_drivers[which])


func _driver(plays: StringName, from: float) -> Skeleton3D:
	var cow := FAR.instantiate()
	add_child(cow)
	var player := cow.get_node("AnimationPlayer") as AnimationPlayer
	player.get_animation(plays).loop_mode = Animation.LOOP_LINEAR
	player.play(plays)
	player.seek(from * player.current_animation_length, true)
	var skeleton := cow.find_children("*", "Skeleton3D")[0] as Skeleton3D
	for mesh: Node in skeleton.get_children():
		mesh.queue_free()
	return skeleton


## No pose touches the horns, so they stay as they are put here: turned about the way it faces, and scaled.
func _horns(skeleton: Skeleton3D, how: Vector4) -> void:
	for side in 2:
		var bone := skeleton.find_bone("horn.L" if side == 0 else "horn.R")
		if bone < 0:
			continue
		var up := deg_to_rad(how.x if side == 0 else -how.z)         # (it faces +Z: its left horn points to +X)
		var stands := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
		var turned := skeleton.get_bone_rest(bone).basis.orthonormalized() * (stands.inverse() * Basis(Vector3.BACK, up) * stands)
		skeleton.set_bone_pose_rotation(bone, turned.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(bone, Vector3.ONE * (how.y if side == 0 else how.w))


func _bigger(skeleton: Skeleton3D, bone: String, by: float) -> void:
	var which := skeleton.find_bone(bone)
	if which >= 0:
		skeleton.set_bone_pose_scale(which, Vector3.ONE * by)


func _model(scene: PackedScene) -> MeshInstance3D:
	return scene.instantiate().find_children("*", "MeshInstance3D")[0] as MeshInstance3D


## One of the herd's coats on a far cow's mesh: for the cattle that graze beside the road.
static func wear(mesh: MeshInstance3D, number: int) -> void:
	var coat := FAR_COATS[WEARS[number % WEARS.size()]]
	for surface in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(surface, _coat(mesh.mesh.surface_get_material(surface) as ShaderMaterial, coat))


static var _coats: Dictionary[String, ShaderMaterial] = {}

static func _coat(plain: ShaderMaterial, picture: Texture2D) -> ShaderMaterial:
	if picture == null:
		return plain
	var key := "%d %s" % [plain.get_instance_id(), picture.resource_path]
	if not _coats.has(key):
		var out := plain.duplicate() as ShaderMaterial
		out.set_shader_parameter(&"picture", picture)
		_coats[key] = out
	return _coats[key]
