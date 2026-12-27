class_name StampedeLook
extends Node3D
## The cattle as they are seen: many meshes on a few skeletons that gallop out of step, so 32 of them cost six animations.
## Near ones are drawn in full, far ones with their simple mesh. The dust that hangs over them.

const NEAR: PackedScene = preload("res://events/look/cow.glb")
const FAR: PackedScene = preload("res://events/look/cow_far.glb")
const NEAR_COATS: Array[Texture2D] = [null, preload("res://events/look/cow_cream.png"), preload("res://events/look/cow_plum.png")]
const FAR_COATS: Array[Texture2D] = [null, preload("res://events/look/cow_cream_far.png"), preload("res://events/look/cow_plum_far.png")]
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
			var coat := (NEAR_COATS if one == near else FAR_COATS)[cow.coat]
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


func _bigger(skeleton: Skeleton3D, bone: String, by: float) -> void:
	var which := skeleton.find_bone(bone)
	if which >= 0:
		skeleton.set_bone_pose_scale(which, Vector3.ONE * by)


func _model(scene: PackedScene) -> MeshInstance3D:
	return scene.instantiate().find_children("*", "MeshInstance3D")[0] as MeshInstance3D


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
