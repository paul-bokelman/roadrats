class_name DesertAir
extends Node3D
## The sun, the sky, the haze and the picture's treatment, for every place: put one desert_air.tscn in it.
## `evening` turns midday (0) into golden hour (1). It may change while playing: nothing is redrawn in between.

const MIDDAY: AirMood = preload("res://look/midday.tres")
const GOLDEN: AirMood = preload("res://look/golden.tres")
const STEPS := 200.0                      ## a change of light redraws the fill light: only this fine
const SKY_BRIGHTNESS := 1.3               ## as in the sky's shader
const SHADOW_LIFT := 1.9                  ## a low sun needs more, or flat ground shades itself in stripes

@export_range(0.0, 1.0) var evening := 0.0:
	set(value):
		var stepped := roundf(clampf(value, 0.0, 1.0) * STEPS) / STEPS
		if stepped == evening and is_node_ready():
			return
		evening = stepped
		if is_node_ready():
			_show_mood()

@onready var sun := $Sun as DirectionalLight3D
@onready var environment: Environment = ($World as WorldEnvironment).environment


func _ready() -> void:
	_show_mood()
	_fit_graphics(&"graphics")
	Settings.changed.connect(_fit_graphics)


func _show_mood() -> void:
	var mood := MIDDAY.toward(GOLDEN, evening)
	sun.rotation_degrees = Vector3(-mood.sun_height, mood.sun_turn, 0.0)
	sun.light_color = mood.sun_colour
	sun.light_energy = mood.sun_energy
	sun.shadow_normal_bias = SHADOW_LIFT / sin(deg_to_rad(mood.sun_height))
	var sky := environment.sky.sky_material as ShaderMaterial
	for key: StringName in [&"high", &"middle", &"low", &"cloud_lit", &"cloud_shade", &"glow", &"glow_size",
			&"fill_above", &"fill_side", &"fill_below"]:
		sky.set_shader_parameter(key, mood.get(key))
	environment.ambient_light_energy = mood.fill_energy
	environment.fog_light_color = mood.haze
	environment.fog_light_energy = SKY_BRIGHTNESS
	environment.fog_depth_begin = mood.haze_begin
	environment.fog_depth_end = mood.haze_end
	environment.fog_depth_curve = mood.haze_curve
	environment.fog_density = mood.haze_most
	environment.tonemap_exposure = mood.exposure


func _fit_graphics(key: StringName) -> void:
	if key == &"graphics":
		Settings.GRAPHICS.apply_air(Settings.graphics, environment, sun)
