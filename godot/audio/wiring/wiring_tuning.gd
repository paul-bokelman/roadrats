class_name WiringTuning
extends Resource
## The numbers of audio/wiring/: when a sound comes and how loud, by what happens. Levels are factors (1: as recorded).
## Vector2 of seconds: any time between the two. The values are in wiring_tuning.tres.

@export_group("Engine")
@export var idle_hz := 0.0                 ## firings a second (what the engine loops are measured in)
@export var gears: Array[float] = []       ## firings a second for each metre a second, by gear
@export var gear_up_hz := Vector2.ZERO     ## it changes up here: with no load, with all of it
@export var gear_down_hz := 0.0
@export var gear_seconds := 0.0            ## the foot is off for so long
@export var grinds := 0.0                  ## share of the changes under load
@export var revs_follow := 0.0             ## a second: how fast the revs get where they belong
@export var load_follow := 0.0
@export var unloaded := 0.0                ## level of the pulling loops with no load
@export var strained := 0.0                ## and with all of it: up a hill, pulling away
@export var holds_speed := 0.0             ## load that is heard at top speed, when the pull itself is nearly nothing
@export var coast_from := Vector2.ZERO     ## hertz: the coasting loop comes in between these
@export var outside := 0.0                 ## level of the truck's own loops for whoever isn't in its cab (there: 1)
@export var front := 0.0                   ## of the engine's level, from under the hood
@export var pipe := 0.0                    ## and out of the exhaust's end (the two are one sound: they add up)
@export var pipe_near := 0.0               ## metres up to which that is as loud as that
@export var cools := 0.0                   ## seconds it ticks after a drive
@export var ticks := Vector2.ZERO          ## seconds between two, at first and at the end
@export var left_for := 0.0                ## seconds it stands with nobody at the wheel until it is heard to be switched off
@export var hunts := 0.0                   ## how much the revs wander at a steady speed, as a share
@export var tries_every := 0.0             ## seconds between two turns of the key when it won't start
@export var backfire_pull := 0.0           ## the load that is a hard pull
@export var backfire_after := 0.0          ## seconds of it, before lifting off can bang
@export var backfire_apart := 0.0          ## seconds from one chance to the next
@export var backfire_one_in := 0           ## of those chances
@export var cough_seconds := 0.0           ## the engine dips for so long
@export var cough_dip := 0.0               ## to this level

@export_group("Rolling")
@export var made_at := 0.0                 ## metres a second that the rolling loops were made at
@export var rolls_from := 0.0
@export var tyres := 0.0
@export var each_side := 0.0               ## of that, from the wheels of each side (two sounds that are not one)
@export var spread := 0.0                  ## what rolls and rattles is put so many times further to its side than a single sound is
@export var uneven := 0.0                  ## how much the road changes the tyres' level as it goes by
@export var trailer_rattle := 0.0
@export var ride_wind := 0.0
@export var ride_wind_cab := 0.0
@export var skids_from := 0.0              ## metres a second sideways
@export var thump_from := 0.0              ## metres a second a spring is pushed in: from here the wheel is heard to take a hit
@export var thump_full := 0.0              ## and here as hard as it gets
@export var thump := Vector2.ZERO          ## its level, lightest and hardest
@export var thump_wait := 0.0              ## seconds until the same wheel is heard again
@export var thump_apart := 0.0             ## and until any other wheel of the same Ride is
@export var thump_judders := 0.0           ## on washboard a wheel must be hit so many times harder to be heard for itself
@export var air_least := 0.0               ## seconds with no wheel on the ground: after that it lands
@export var lands_full := 0.0              ## metres a second it came down with: the hardest landing
@export var toss_full := 0.0               ## metres a second the deck threw its riders up with (Ride.tossed): as hard as it gets
@export var toss_lands := 0.0              ## the springs' level then, if no wheel was heard to take it
@export var groans_from := 0.0             ## metres the frame is twisted further (one corner up, the next down): it groans
@export var bumps_every := Vector2.ZERO    ## at made_at, only where the road is too smooth to hit a wheel
@export var bump := Vector2.ZERO           ## their level
@export var bump_clanks := 0.0             ## share that is heard at the hitch too
@export var creaks_every := Vector2.ZERO
@export var creaks_from := 0.0             ## how hard the deck is pushed about (Ride.felt)
@export var slack := 0.0                   ## a change in how it speeds up (metres per second per second) that clanks
@export var squeals_below := 0.0           ## braking hard, below this speed
@export var squeals_from := 0.0
@export var slides_from := 0.0             ## Ride.felt that moves the load
@export var crash_from := 0.0              ## metres a second lost: a crash, below it only a knock

@export_group("Parts and cargo")
@export var rattle := 0.0                  ## level of a part that is about to go, at speed
@export var rattles_curve := 0.0           ## how soon a little looseness is heard (under 1: soon)
@export var rattles_full := 0.0            ## metres a second at which it shakes all it can
@export var rattles_felt := 0.0            ## and for each metre per second per second the deck is pushed about (Ride.felt)
@export var rattle_pitch := Vector2.ZERO   ## nearly tight, about to go
@export var drags_full := 0.0              ## metres a second: a corner with no wheel ploughs as loud as it gets
@export var drag := 0.0                    ## which is this level
@export var rope_creaks_every := Vector2.ZERO      ## tight ropes, under way
@export var creak_levels := Vector2.ZERO   ## a tight rope's creak, and one nearly off
@export var creak_pitches := Vector2.ZERO  ## and how high: it rises as it loosens
@export var creaks_standing := 0.0         ## looseness from which it also creaks standing still, the engine shaking it
@export var slip_levels := Vector2.ZERO    ## a slip of a rope still tight, and of one nearly off
@export var creaks_loose := 0.0            ## so many times as often when a rope is about to let go
@export var scrapes_from := 0.0            ## metres a second the statue slides over what it stands on
@export var scrapes_full := 0.0

@export_group("People")
@export var breath_rests := 0.0            ## strength above which he only breathes if you stand beside him: not at all
@export var breath_hard := 0.0             ## below it: open-mouthed
@export var breath_ragged := 0.0           ## below it: ragged
@export var breath_every := Vector2.ZERO   ## seconds between two breaths: nothing left, plenty left
@export var breath_pitches := Vector2.ZERO ## laboured breath, and with nothing left: higher and tighter
@export var own_breath := 0.0              ## his own, in his own ears
@export var relief_from := 0.0             ## strength that comes back at once: a long breath out
@export var thrown_from := 0.0             ## metres a second of what he rode
@export var thrown_within := 0.0           ## seconds after it that a fall is a fall off it
@export var own_steps := 0.0
@export var step_as_given := 0.0           ## the volume that a full step comes with
@export var small := 0.0                   ## smaller than this, he pads
@export var falls_after := 0.0             ## seconds until the body is on the ground
@export var burps := 0.0                   ## share of the bottles
@export var bites_every := Vector2.ZERO
@export var strains_after := 0.0           ## seconds he heaves, drags or pushes until he groans
@export var strains_every := Vector2.ZERO
@export var own_strain := 0.0              ## his own groans, in his own ears

@export_group("World")
@export var winds: Dictionary[int, StringName] = {}        ## by RoadStretch.Kind
@export var echoes: Dictionary[int, StringName] = {}       ## AudioTuning.echoes, by the same
@export var wind := 0.0
@export var wind_still := 0.0             ## as many times as loud for whoever stands still
@export var wind_fades := 0.0
@export var wind_breathes := 0.0           ## how much it comes and goes
@export var gusts_every := Vector2.ZERO
@export var far_every := Vector2.ZERO      ## one of `far`
@export var far: Array[StringName] = []
@export var far_golden: Array[StringName] = []
@export var far_dusk: Array[StringName] = []
@export var far_night: Array[StringName] = []
@export var golden_from := 0.0             ## DesertAir.day from which the far things are golden hour's, dusk's, and night's
@export var dusk_from := 0.0
@export var night_from := 0.0
@export var golden_at := 0.0               ## DesertAir.day at which the clock speaks
@export var dusk_at := 0.0
@export var hours := 0.0                   ## level of the hour's bed
@export var breathes_fast := 0.0           ## how fast wind and beds come and go (1: a swell lasts about 100 s)
@export var wind_night := 0.0              ## the wind's level at night
@export var wire := 0.0                    ## the wire's hum after a gust
@export var wire_seconds := 0.0

@export_group("Menu")
@export var starts_after := 0.0            ## seconds from the door to the starter
@export var menu_birds := Vector2.ZERO
@export var menu_signs := Vector2.ZERO
@export var menu_near := 0.0

@export_group("Events")
@export var moos_every := Vector2.ZERO

@export_group("Stops")
@export var stop_near := 0.0               ## metres from its middle: then its sounds are there
@export var room := 0.0                    ## level of its loops
@export var scrap_every := Vector2.ZERO
@export var pump_seconds := 0.0
@export var pump_burns := 0.0              ## seconds the blown-up pump roars
@export var pump_smoulders := 0.0          ## its level after that
@export var place_far := 0.0               ## metres from a stop's or a find's middle: from there what flaps, turns and bangs at it is heard
@export var place := 0.0                   ## level of what goes on there
@export var place_near := 0.0              ## metres: up to there it is as loud as recorded
@export var place_nears: Dictionary[StringName, float] = {}    ## by its id, where that differs (flies are small)
@export var scrap := 0.0                   ## level of the scrapyard's own tin and spanners, among them
@export var place_speaks := Vector2.ZERO   ## seconds from one bang or creak to the next
@export var place_spoken := Vector2.ZERO   ## how loud one is

@export_group("Hero sounds")
@export var arrives_after := 0.0           ## seconds with the engine off: first the quiet, then the note
@export var ghost_after := 0.0
