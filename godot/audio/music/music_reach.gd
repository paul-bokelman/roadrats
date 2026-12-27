class_name MusicReach
extends Resource
## How far the music of a thing carries, and what walls do to it. "Open" is where he hears it freely, "shut" through the walls.

@export var level := 0.0               ## dB, right beside it
@export var full := 1.0                ## metres: no louder when nearer
@export var fall := 5.0                ## dB lost each time the distance doubles
@export var gone := 25.0               ## metres: nothing any more
@export var shut_level := -4.0         ## dB on top of that behind the walls
@export var open_low := 200.0          ## Hz: nothing below this is heard
@export var open_high := 5000.0        ## nor above this
@export var shut_low := 350.0
@export var shut_high := 1500.0


## dB lost over a distance; MusicSource.SILENT where it is gone.
func loss(metres: float) -> float:
	if metres >= gone:
		return MusicSource.SILENT
	var lost := -fall * log(maxf(metres, full) / full) / log(2.0)
	return lost + linear_to_db(1.0 - smoothstep(gone * 0.7, gone, metres))
