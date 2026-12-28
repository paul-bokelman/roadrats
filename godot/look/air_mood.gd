class_name AirMood
extends Resource
## The desert's light at one time of day: midday, golden, late, sunset, afterglow, dusk and night (.tres). DesertAir blends from each to the next.

@export_group("Sun")                      ## (at night: the moon's light)
@export var sun_colour := Color.WHITE
@export var sun_energy := 1.0
@export var sun_height := 50.0            ## degrees over the horizon
@export var sun_turn := 0.0               ## degrees round
@export var sun_size := 0.022             ## of its disc in the sky, radians
@export var disc := Color(1.0, 0.97, 0.88)
@export_group("Sky")
@export var high := Color.WHITE
@export var middle := Color.WHITE
@export var low := Color.WHITE
@export var cloud_lit := Color.WHITE
@export var cloud_shade := Color.WHITE
@export var glow := Color.BLACK           ## round the sun
@export var glow_size := 8.0
@export var stars := 0.0                  ## 0 none, 1 a sky full
@export var moon := 0.0                   ## how much of the moon is there
@export_group("Fill")                     ## what lights the shade: never seen, only felt
@export var fill_above := Color.WHITE
@export var fill_side := Color.WHITE
@export var fill_below := Color.WHITE
@export var fill_energy := 1.0
@export_group("Haze")
@export var haze := Color.WHITE
@export var haze_far := Color.WHITE       ## what the haze turns to far off
@export var haze_turn := 900.0            ## metres by which it has turned
@export var haze_begin := 60.0            ## metres
@export var haze_end := 2600.0
@export var haze_curve := 0.6             ## below 1: it comes on quickly, then slowly
@export var haze_most := 0.9
@export var haze_sun := 0.0               ## how much the haze lights up toward the sun
@export_group("Picture")
@export var exposure := 1.0
@export var dust := 0.0                   ## specks of dust drifting in the light, round whoever looks


## A mood between this one and another: 0 this, 1 the other.
func toward(other: AirMood, weight: float) -> AirMood:
	var out := AirMood.new()
	for property: Dictionary in get_script().get_script_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE:
			var key: StringName = property.name
			out.set(key, lerp(get(key), other.get(key), weight))
	return out
