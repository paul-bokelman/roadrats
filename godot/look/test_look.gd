extends TestSuite
## The library is whole, the two palettes agree, and the air can be at any time from midday to night.

const LAND: Array[String] = ["sand", "rock", "asphalt", "dirt"]


func test_every_material_is_named_after_its_file() -> void:
	for file: String in DirAccess.get_files_at("res://look/materials"):
		if file.ends_with(".tres"):
			var material := load("res://look/materials/" + file) as Material
			check(material != null, "%s does not load" % file)
			eq(material.resource_name, file.get_basename(), file)
	for land: String in LAND:
		check(ResourceLoader.exists("res://look/materials/%s.tres" % land), "no material %s" % land)


func test_the_models_and_the_game_share_one_palette() -> void:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/kit/palette.py"))
	var line := RegEx.create_from_string("(?m)^([A-Z_]+) = \\(([\\d., ]+)\\)")
	var python: Dictionary[String, Color] = {}
	for found: RegExMatch in line.search_all(text):
		var parts := found.get_string(2).split_floats(",")
		python[found.get_string(1)] = Color(parts[0], parts[1], parts[2])
	var shared := 0
	var constants := (Palette as GDScript).get_script_constant_map()
	for key: String in constants:
		if constants[key] is Color:
			shared += 1
			check(python.has(key) and python[key].is_equal_approx(constants[key]), "%s is not the same in tools/kit/palette.py" % key)
	check(shared > 0, "the palette has no colours")


func test_moods_blend() -> void:
	var between := DesertAir.MIDDAY.toward(DesertAir.GOLDEN, 0.5)
	near(between.sun_height, (DesertAir.MIDDAY.sun_height + DesertAir.GOLDEN.sun_height) / 2.0, "the sun is half way down")
	for i: int in DesertAir.MOODS.size():
		check(DesertAir.mood_at(DesertAir.TIMES[i]).haze.is_equal_approx(DesertAir.MOODS[i].haze), "mood %d is whole at its time" % i)
	check(DesertAir.mood_at(0.7).sun_height < DesertAir.GOLDEN.sun_height, "between golden hour and sunset the sun is lower than at golden hour")
	check(DesertAir.mood_at(0.7).sun_height > DesertAir.SUNSET.sun_height, "and higher than at sunset")
	check(DesertAir.NIGHT.stars > 0.9 and DesertAir.MIDDAY.stars == 0.0, "stars at night only")


func test_the_air_follows_the_day_and_the_graphics_level() -> void:
	var air := (load("res://look/desert_air.tscn") as PackedScene).instantiate() as DesertAir
	add_child(air)
	var noon := air.sun.light_color
	air.day = DesertAir.GOLDEN_AT
	check(air.sun.light_color.b < noon.b, "the evening sun is warmer")
	near(air.sun.rotation_degrees.x, -DesertAir.GOLDEN.sun_height, "and lower")
	near(air.evening, 1.0, "the old name says golden hour")
	air.day = 0.8
	var set_at := air.sun.rotation_degrees.y
	check(air.sun.rotation_degrees.x <= -DesertAir.LOWEST_LIGHT + 0.01, "at sunset the light still comes from over the horizon")
	air.day = DesertAir.DUSK_AT
	near(air.sun.light_energy, 0.0, "at dusk the sun's light is out")
	air.day = 1.0
	check(air.sun.light_energy > 0.2 and air.sun.light_color.b > air.sun.light_color.r, "at night the moon gives a little blue light")
	check(absf(air.sun.rotation_degrees.y - set_at) > 90.0, "from another side than the sun set on")
	check(air.environment.ambient_light_energy > 0.3, "and the shade is filled enough to walk by")
	air.evening = 0.5
	near(air.day, 0.5 * DesertAir.GOLDEN_AT, "the old name still sets the day")
	Settings.graphics = Settings.Graphics.LOW
	check(not air.environment.ssao_enabled and not air.environment.glow_enabled, "Low drops contact shade and bloom")
	check(air.sun.shadow_enabled, "but never the sun's shadow")
	Settings.graphics = Settings.Graphics.HIGH
	check(air.environment.ssao_enabled, "High has contact shade")
	air.free()


func test_models_from_blender_get_the_library() -> void:
	var given := StandardMaterial3D.new()
	given.resource_name = "paint_main"
	given.albedo_color = Color.RED
	var paint := LookDress.material_for(given) as ShaderMaterial
	eq(paint.shader, (load("res://look/materials/paint.tres") as ShaderMaterial).shader, "the library's shader")
	eq(paint.get_shader_parameter(&"base"), Color.RED, "with the model's colour")
	given.resource_name = "no_such_thing"
	given.albedo_color = Color.WHITE
	eq(LookDress.material_for(given).resource_name, "toy", "an unknown name is a toy")
