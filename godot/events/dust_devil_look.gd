class_name DustDevilLook
extends Node3D
## The dust devil as it is seen: the artist's parts, turned and bent in their shader, what flies round in it, tumbleweeds that
## roll before it, and the sand in the eyes of whoever is inside.

const SHADER: Shader = preload("res://events/dust_devil.gdshader")
const BANDS: Texture2D = preload("res://events/look/dust_devil_dust_bands.png")
const CORE: Texture2D = preload("res://events/look/dust_devil_dust_core.png")
const SKIRT: Texture2D = preload("res://events/look/dust_devil_dust_skirt.png")
const DEBRIS: PackedScene = preload("res://events/look/debris.glb")
const WEED: PackedScene = preload("res://events/look/tumbleweed.glb")
const TURNS: Dictionary[String, float] = {"core": 0.80, "ring_1": 0.62, "ring_2": 0.52, "ring_3": 0.43, "ring_4": 0.35, "ring_5": 0.28,
		"ring_6": 0.22, "ribbon_1": 0.46, "ribbon_2": 0.38, "skirt_1": 0.34, "skirt_2": 0.20}
const ROUND := 7                            ## things that fly round
const AHEAD := 3                            ## tumbleweeds on the ground
const WEED_RADIUS := 0.46
const TOP := 17.0
const SIZE := 1.9                           ## how much larger than it was drawn: 25 m tall, its skirt 21 across
const INSIDE := 7.5                         ## metres from its middle: the haze begins
const AIR_EVERY := 1.0                      ## seconds between two looks at the hour
const PALER := 0.45                         ## how far its edge is from the air's colour towards white

static var _scene: PackedScene                 ## kept: let go of, all of it would be made ready again when the dust devil comes
var _devil: DustDevil
var _materials: Array[ShaderMaterial] = []
var _flying: Array[Node3D] = []
var _rolling: Array[Node3D] = []
var _dust: DustPuff
var _was := Vector3.ZERO
var _lean := Vector2.ZERO
var _air: DesertAir = null
var _air_wait := 0.0

@onready var _haze: MeshInstance3D = $Haze
@onready var _parts: Node3D = $Parts


static func create() -> DustDevilLook:
	if _scene == null:
		_scene = load("res://events/dust_devil_look.tscn")
	var out := _scene.instantiate() as DustDevilLook
	for part: Node in out.get_node(^"Parts").get_children():         # (before it is in the place: what it wears in its file is never drawn)
		out._dress(part as MeshInstance3D)
	return out


## One of each surface it has, standing still and doing nothing: EventsRehearsal.
static func sample() -> DustDevilLook:
	var out := create()
	out.add_child(DEBRIS.instantiate())
	out.add_child(WEED.instantiate())
	var haze := out.get_node(^"Haze") as MeshInstance3D
	(haze.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"strength", 0.0)
	haze.show()
	return out


func setup(devil: DustDevil) -> void:
	_devil = devil
	_was = devil.centre
	var debris := DEBRIS.instantiate()
	for i in ROUND:
		var kind: String = ["hat", "newspaper", "weed", "plank"][i % 4]
		var one := WEED.instantiate() as Node3D if kind == "weed" else debris.get_node(kind).duplicate() as Node3D
		add_child(one)
		_flying.append(one)
	debris.free()
	for i in AHEAD:
		var weed := WEED.instantiate() as Node3D
		add_child(weed)
		_rolling.append(weed)
	_dust = DustPuff.trail(self, 56, Vector3(6.5, 0.5, 6.5), 1.5)
	_parts.scale = Vector3.ONE * SIZE
	var airs := get_tree().root.find_children("*", "DesertAir", true, false)
	_air = airs[0] as DesertAir if not airs.is_empty() else null
	show_it()


func _dress(part: MeshInstance3D) -> void:
	var called := String(part.name)
	var out := ShaderMaterial.new()
	out.shader = SHADER
	out.set_shader_parameter(&"picture", CORE if called == "core" else (SKIRT if called.begins_with("skirt") else BANDS))
	out.set_shader_parameter(&"foot", part.position.y)
	out.set_shader_parameter(&"turns", TURNS[called])
	out.set_shader_parameter(&"slides", 0.10 if called.begins_with("ring") else 0.0)
	out.set_shader_parameter(&"sways", 0.0 if called.begins_with("skirt") else 1.0)
	out.set_shader_parameter(&"whole", called.begins_with("ring"))
	out.set_shader_parameter(&"is_core", called == "core")
	out.render_priority = -2 if called == "core" else 0
	part.material_override = out
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin = 5.0
	_materials.append(out)


func show_it() -> void:
	var clock := _devil.seconds
	var grown := smoothstep(0.0, DustDevil.GROWS, clock)
	var dying := smoothstep(_devil.T.devil_seconds - DustDevil.DIES, _devil.T.devil_seconds, clock)
	_parts.position = _devil.centre
	var goes := (_devil.centre - _was) / maxf(get_process_delta_time(), 0.001)
	_was = _devil.centre
	_lean = _lean.lerp(Vector2(-goes.x, -goes.z).limit_length(12.0) * 0.28, 0.04)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"clock", clock)
		material.set_shader_parameter(&"width", lerpf(0.2, 1.0, grown))
		material.set_shader_parameter(&"up_to", lerpf(1.0, TOP + 3.0, grown))
		material.set_shader_parameter(&"above", lerpf(-2.5, TOP, dying))
		material.set_shader_parameter(&"lean", _lean)
	_air_wait -= get_process_delta_time()
	if _air_wait <= 0.0 and is_instance_valid(_air):
		_air_wait = AIR_EVERY
		var haze := DesertAir.mood_at(_air.day).haze
		var edge := haze.lerp(Color.WHITE, PALER)
		var shows := clampf((0.95 - haze.get_luminance()) * 1.6, 0.25, 1.0)      # (midday 0.25, dusk 0.8, night all of it)
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"edge", edge)
			material.set_shader_parameter(&"edge_shows", shows)
	_dust.position = _devil.centre + Vector3.UP * 0.3
	_dust.emitting = _devil.strength > 0.3
	_show_what_flies(clock)
	_show_haze(clock)


func _show_what_flies(clock: float) -> void:
	for i in _flying.size():
		var high := 1.8 + 9.0 * fposmod(i * 0.618, 1.0) + 0.7 * sin(clock * 1.3 + i * 2.0)
		var turns := lerpf(0.40, 0.24, high / 11.0)
		var angle := TAU * (clock * turns + i / float(_flying.size()))
		var out := lerpf(3.4, 6.2, high / 11.0)
		var one := _flying[i]
		one.position = _devil.centre + Vector3(sin(angle) * out, high * _devil.strength, cos(angle) * out)
		one.rotation = Vector3(clock * (2.0 + i * 0.4), clock * 3.0, i * 1.0)
		one.visible = _devil.strength > 0.25
	for i in _rolling.size():
		var before := _devil.where(clock + 1.2 + i * 0.5)
		var hops := absf(sin(clock * (2.6 + i * 0.5) + i)) * 0.9
		before += Vector3(sin(i * 2.4 + clock * 0.4), 0.0, cos(i * 3.1 + clock * 0.3)) * 7.0
		var weed := _rolling[i]
		var moved := before - weed.position
		weed.position = Vector3(before.x, _devil.desert.height(before.x, before.z) + WEED_RADIUS + hops, before.z)
		moved.y = 0.0
		if moved.length() < 4.0 and moved.length() > 0.0001:
			weed.basis = Basis(Vector3.UP.cross(moved).normalized(), moved.length() / WEED_RADIUS) * weed.basis.orthonormalized()
		weed.visible = _devil.strength > 0.1


func _show_haze(clock: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := camera.global_position - _devil.centre
	var inside := _devil.strength * (1.0 - smoothstep(INSIDE * 0.55, INSIDE * 1.35, Vector2(at.x, at.z).length())) * (1.0 - smoothstep(6.0, 9.0, at.y))
	_haze.visible = inside > 0.01
	if _haze.visible:
		_haze.global_position = camera.global_position - camera.global_basis.z
		var material := _haze.mesh.surface_get_material(0) as ShaderMaterial
		material.set_shader_parameter(&"strength", inside)
		material.set_shader_parameter(&"clock", clock)
