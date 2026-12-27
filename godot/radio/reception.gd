class_name Reception
extends RefCounted
## How well the truck's radio hears its station, 0 to 1: open flats are best, rock is in the way in a canyon, and down where
## the ravine is there is nothing. It wanders a little with the way and with time, never the same in two canyons.

const T: RadioTuning = preload("res://radio/radio_tuning.tres")

static var _wander := _noise()


## metres: along the road. from_ravine: metres from its middle. seconds: the music's clock.
static func at(kind: RoadStretch.Kind, metres: float, from_ravine: float, seconds: float) -> float:
	var good := T.reception_flats
	var wanders := 0.0
	match kind:
		RoadStretch.Kind.CANYON:
			good = T.reception_canyon
			wanders = T.canyon_wanders
		RoadStretch.Kind.HILLS, RoadStretch.Kind.CLIMB, RoadStretch.Kind.RAVINE:
			good = T.reception_hills
			wanders = T.hills_wander
	good += wanders * clampf(_wander.get_noise_2d(metres / T.wander_metres, seconds / T.wander_seconds) * 2.0, -1.0, 1.0)
	return clampf(good * smoothstep(T.ravine_nothing, T.ravine_over, from_ravine), 0.0, 1.0)


static func _noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0
	return noise
