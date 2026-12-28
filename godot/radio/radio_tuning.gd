class_name RadioTuning
extends Resource
## The numbers of all music in the world: radio_tuning.tres. Why they are what they are: docs/MUSIC.md.

@export_group("The truck's radio")
@export var cab: MusicReach
@export var quiet := -8.0                  ## dB, turned down
@export var own_level := -5.0              ## dB, the owner's tracks that nothing has prepared: they are louder
@export var between := 0.8                 ## seconds between two pieces on a station
@export var walls_metres := 2.0            ## outside the cab, over this distance its walls come in between
@export var looks_at_degrees := 9.0        ## this near to a knob he looks at it

@export_group("Retuning")
@export var old_goes := 0.2                ## seconds
@export var searches := Vector2(0.4, 1.0)  ## seconds of static alone, at least and at most
@export var warms_up := 1.0                ## the same, switched on
@export var new_comes := 1.0               ## seconds
@export var knob_turns := 0.9              ## radians a turn of the dial
@export var knob_seconds := 0.18

@export_group("Reception")
@export var music_falls := 14.0            ## dB, from good to nothing
@export var static_at_best := -14.0        ## dB, under a good station (the file is 12 dB quieter than the music)
@export var static_at_worst := 8.0         ## with nothing else there
@export var static_alone := 6.0            ## between two stations
@export var follows := 0.35                ## how fast it changes, a second
@export var reception_flats := 1.0
@export var reception_hills := 0.85
@export var hills_wander := 0.1
@export var reception_canyon := 0.4
@export var canyon_wanders := 0.2          ## each way
@export var wander_metres := 90.0          ## it changes over this much road
@export var wander_seconds := 14.0         ## or this much time
@export var ravine_nothing := 25.0         ## metres from its middle: nothing
@export var ravine_over := 130.0           ## and from here on as beside it

@export_group("Places")
@export var jukebox: MusicReach
@export var jukebox_waits := Vector2(20.0, 60.0)     ## seconds of nothing between two pieces
@export var pocket: MusicReach
@export var pocket_waits := Vector2(120.0, 200.0)
@export var silent_visits := 0.5           ## chance that a place's music isn't on in this run
@export var doorway := 3.0                 ## metres before a door over which the walls give the music back

@export_group("Rare pieces")
@export var rare_level := -3.0             ## dB
@export var rare_in := 8.0                 ## seconds
@export var rare_out := 15.0
@export var rare_flees := 3.5              ## the same for a crisis or a hero sound
@export var rare_most := 1                 ## so many in a run (of 15 to 20 minutes), the sunset's not counted
@export var rare_waits := Vector2(240.0, 420.0)      ## seconds since any music, or since the run began
@export var rare_calm := 30.0              ## seconds of calm driving before one
@export var rare_speed := 5.0              ## metres a second: slower isn't driving (the road is rough)
@export var rare_no_voice := 10.0          ## seconds nobody has spoken
@export var rare_place := 300.0            ## metres to the next place
@export var rare_hero := 20.0              ## seconds around a hero sound
@export var rare_asks := 30.0              ## seconds between two chances
@export var rare_chance := 0.333
@export var rare_not_before := 0.2         ## of the day (0 midday, 1 night)
@export var rare_not_after := 0.7          ## from here on the sunset's piece is waited for
@export var rare_likes := 0.5              ## from here on the chance doubles
@export var sunset_piece := 4              ## rare_<this>.ogg is kept for the sunset: the longest, and it comes in slowly
@export var sunset_day := Vector2(0.78, 0.83)        ## of the day: it begins in here, so it is over before dusk (0.9)


static func standard() -> RadioTuning:
	return load("res://radio/radio_tuning.tres") as RadioTuning
