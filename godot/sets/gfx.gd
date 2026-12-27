class_name Gfx
## Switches a set's costly light on and off with the player's graphics level. The rest of the picture is GraphicsTuning's.

const SSAO: Array[bool] = [false, false, true]            ## Low, Medium, High
const GLOW: Array[bool] = [false, true, true]
const LAMP_SHADOWS: Array[bool] = [false, true, true]
const ENV_GROUP := &"gfx_env"
const LIGHT_GROUP := &"gfx_light"
const INDOORS := 1 << 18         ## render layer of rooms: a sun without shadows would shine through their walls, so it leaves them out

static var _hooked := false


## Call it with the environment of every WorldEnvironment in the group "gfx_env".
static func setup_env(env: Environment) -> void:
	_follow_settings()
	env.ssao_enabled = SSAO[Settings.graphics]
	env.glow_enabled = GLOW[Settings.graphics]


## Puts a light under quality control. shadow: it casts one when there is budget.
static func manage(light: Light3D, shadow := false) -> void:
	_follow_settings()
	light.set_meta(&"shadow", shadow)
	light.add_to_group(LIGHT_GROUP)
	_setup_light(light)


static func _setup_light(light: Light3D) -> void:
	light.shadow_enabled = light.get_meta(&"shadow", false) and LAMP_SHADOWS[Settings.graphics]
	if light is DirectionalLight3D:
		light.light_cull_mask = light.light_cull_mask | INDOORS if light.shadow_enabled else light.light_cull_mask & ~INDOORS


static func _follow_settings() -> void:
	if _hooked:
		return
	_hooked = true
	Settings.changed.connect(func(key: StringName) -> void:
		if key != &"graphics":
			return
		var tree := Settings.get_tree()
		for node: Node in tree.get_nodes_in_group(ENV_GROUP):
			setup_env((node as WorldEnvironment).environment)
		for node: Node in tree.get_nodes_in_group(LIGHT_GROUP):
			_setup_light(node as Light3D))
