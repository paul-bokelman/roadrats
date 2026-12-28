class_name DesertAir
extends Node3D
## The sun, the sky, the haze and the picture's treatment, for every place: put one desert_air.tscn in it.
## `day` runs from midday (0) through golden hour (0.6), sunset (0.8) and dusk (0.9) to a starry night (1): the run's clock
## (`Run.day()`). It may change while playing: nothing is redrawn in between two steps.
## For pictures: `-- --air-day=0.9` holds any scene's air at that time, whatever its own script asks for.

const MIDDAY: AirMood = preload("res://look/midday.tres")
const GOLDEN: AirMood = preload("res://look/golden.tres")
const SUNSET: AirMood = preload("res://look/sunset.tres")
const LATE: AirMood = preload("res://look/late.tres")             ## (between golden hour and sunset: without it the sky passes through mauve)
const AFTERGLOW: AirMood = preload("res://look/afterglow.tres")   ## (between sunset and dusk: without it the sky passes through pink)
const DUSK: AirMood = preload("res://look/dusk.tres")
const NIGHT: AirMood = preload("res://look/night.tres")
const MOODS: Array[AirMood] = [MIDDAY, GOLDEN, LATE, SUNSET, AFTERGLOW, DUSK, NIGHT]
const TIMES: PackedFloat32Array = [0.0, 0.6, 0.7, 0.8, 0.85, 0.9, 1.0]      ## when each mood is whole
const GOLDEN_AT := 0.6
const MOONLIT_FROM := 0.85                 ## from here to night, what is `moonlit` (the statue) takes on its own faint light
const DUSK_AT := 0.9                      ## the sun's light is out; after it the moon's comes up
const STEPS := 400.0                      ## a change of light redraws the fill light: only this fine
const SKY_BRIGHTNESS := 1.3               ## as in the sky's shader
const SHADOW_LIFT := 1.9                  ## a low sun needs more, or flat ground shades itself in stripes
const LOWEST_LIGHT := 9.0                 ## degrees: the sun's light never comes from lower, or shadows have no end
const MOON_HEIGHT := 34.0                 ## where the moon hangs, all evening
const MOON_TURN := -150.0

@export_range(0.0, 1.0) var day := 0.0:
	set(value):
		if _held >= 0.0:
			value = _held
		var stepped := roundf(clampf(value, 0.0, 1.0) * STEPS) / STEPS
		if stepped == day and is_node_ready():
			return
		day = stepped
		if is_node_ready():
			_show_mood()

## The old name: 0 midday, 1 golden hour. (Until everything says `day`.)
var evening: float:
	get:
		return clampf(day / GOLDEN_AT, 0.0, 1.0)
	set(value):
		day = clampf(value, 0.0, 1.0) * GOLDEN_AT

static var _airs := 0                     ## how many there are: with none, nothing is hazed (a model on a plain ground, a menu)
var _held := -1.0                         ## `--air-day=0.9` on the command line: that time, whatever the scene asks for

@onready var sun := $Sun as DirectionalLight3D
@onready var environment: Environment = ($World as WorldEnvironment).environment
@onready var _dust := $Dust as GPUParticles3D


func _enter_tree() -> void:
	_airs += 1


func _exit_tree() -> void:
	_airs -= 1
	if _airs == 0:
		RenderingServer.global_shader_parameter_set(&"haze_near", Vector4.ZERO)


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--air-day="):
			_held = arg.get_slice("=", 1).to_float()
			day = _held
	_show_mood()
	_fit_graphics(&"graphics")
	Settings.changed.connect(_fit_graphics)


## The light at a time of day.
static func mood_at(time: float) -> AirMood:
	var last := TIMES.size() - 1
	for i: int in last:
		if time <= TIMES[i + 1]:
			var share := (time - TIMES[i]) / (TIMES[i + 1] - TIMES[i])
			return MOODS[i].toward(MOODS[i + 1], pow(share, 1.5) if i == 0 else share)      # (midday lingers)
	return MOODS[last]


static func way(height: float, turn: float) -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(-height), deg_to_rad(turn), 0.0)).z


func _show_mood() -> void:
	var mood := mood_at(day)
	var moonlit := day > DUSK_AT
	var height := MOON_HEIGHT if moonlit else maxf(mood.sun_height, LOWEST_LIGHT)
	sun.rotation_degrees = Vector3(-height, MOON_TURN if moonlit else mood.sun_turn, 0.0)
	sun.light_color = NIGHT.sun_colour if moonlit else mood.sun_colour
	sun.light_energy = NIGHT.sun_energy * (day - DUSK_AT) / (1.0 - DUSK_AT) if moonlit else mood.sun_energy
	sun.shadow_normal_bias = minf(SHADOW_LIFT / sin(deg_to_rad(height)), 7.0)
	var sky := environment.sky.sky_material as ShaderMaterial
	for key: StringName in [&"high", &"middle", &"low", &"cloud_lit", &"cloud_shade", &"glow", &"glow_size",
			&"fill_above", &"fill_side", &"fill_below", &"sun_size", &"disc", &"stars", &"moon"]:
		sky.set_shader_parameter(key, mood.get(key))
	sky.set_shader_parameter(&"sun_way", way(mood.sun_height, mood.sun_turn))
	sky.set_shader_parameter(&"moon_way", way(MOON_HEIGHT, MOON_TURN))
	sky.set_shader_parameter(&"cloud_turn", deg_to_rad(MIDDAY.sun_turn))
	environment.ambient_light_energy = mood.fill_energy
	environment.fog_light_color = mood.haze
	environment.fog_light_energy = SKY_BRIGHTNESS
	environment.fog_depth_begin = mood.haze_begin
	environment.fog_depth_end = mood.haze_end
	environment.fog_depth_curve = mood.haze_curve
	environment.fog_density = mood.haze_most
	environment.fog_sun_scatter = mood.haze_sun
	var near := mood.haze.srgb_to_linear() * SKY_BRIGHTNESS
	var far := mood.haze_far.srgb_to_linear() * SKY_BRIGHTNESS
	var light := mood.sun_colour.srgb_to_linear() * mood.sun_energy
	var to_sun := way(mood.sun_height, mood.sun_turn)
	RenderingServer.global_shader_parameter_set(&"haze_near", Vector4(near.r, near.g, near.b, mood.haze_most))
	RenderingServer.global_shader_parameter_set(&"haze_far", Vector4(far.r, far.g, far.b, mood.haze_turn))
	RenderingServer.global_shader_parameter_set(&"haze_span", Vector4(mood.haze_begin, mood.haze_end, mood.haze_curve, mood.haze_sun))
	RenderingServer.global_shader_parameter_set(&"haze_glow", Vector4(light.r, light.g, light.b, clampf((day - MOONLIT_FROM) / (1.0 - MOONLIT_FROM), 0.0, 1.0)))
	RenderingServer.global_shader_parameter_set(&"haze_sun", Vector4(to_sun.x, to_sun.y, to_sun.z, 0.0))
	environment.tonemap_exposure = mood.exposure
	_dust.visible = mood.dust > 0.02
	var specks := _dust.material_override as ShaderMaterial
	specks.set_shader_parameter(&"light", sun.light_color * mood.dust * 0.5)
	specks.set_shader_parameter(&"toward", sun.global_basis.z)


func _fit_graphics(key: StringName) -> void:
	if key == &"graphics":
		Settings.GRAPHICS.apply_air(Settings.graphics, environment, sun)
