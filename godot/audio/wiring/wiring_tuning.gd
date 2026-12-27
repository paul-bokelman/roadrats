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
@export var cools := 0.0                   ## seconds it ticks after a drive
@export var ticks := Vector2.ZERO          ## seconds between two, at first and at the end
@export var left_for := 0.0                ## seconds it stands with nobody at the wheel until it is heard to be switched off
@export var hunts := 0.0                   ## how much the revs wander at a steady speed, as a share
@export var tries_every := 0.0             ## seconds between two turns of the key when it won't start

@export_group("Rolling")
@export var made_at := 0.0                 ## metres a second that the rolling loops were made at
@export var rolls_from := 0.0
@export var tyres := 0.0
@export var uneven := 0.0                  ## how much the road changes the tyres' level as it goes by
@export var trailer_rattle := 0.0
@export var ride_wind := 0.0
@export var ride_wind_cab := 0.0
@export var skids_from := 0.0              ## metres a second sideways
@export var bumps_every := Vector2.ZERO    ## at made_at; on dirt twice as often
@export var bump := Vector2.ZERO           ## their level
@export var bump_clanks := 0.0             ## share that is heard at the hitch too
@export var creaks_every := Vector2.ZERO
@export var creaks_from := 0.0             ## how hard the deck is pushed about (Ride.felt)
@export var slack := 0.0                   ## a change in how it speeds up (metres per second per second) that clanks
@export var squeals_below := 0.0           ## braking hard, below this speed
@export var squeals_from := 0.0
@export var slides_from := 0.0             ## Ride.felt that moves the load
@export var crash_from := 0.0              ## metres a second lost: a crash, below it only a knock

@export_group("Tiger")
@export var breath := 0.0
@export var roar_apart := 0.0              ## seconds; sooner than that it snarls
@export var eats_every := 0.0
@export var steps_every := 0.0             ## metres
@export var hits_after := 0.0              ## a paw through the bars rattles them after so many seconds

@export_group("People")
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
@export var dusk_from := 0.0               ## DesertAir.evening
@export var dusk := 0.0

@export_group("The loose cage")
@export var creeps_from := 0.0            ## metres a second on the deck that it scrapes from, without a strap
@export var gives_from := 0.0             ## and with one
@export var slides_fast := 0.0            ## metres a second at which it is loudest
@export var slide := Vector2.ZERO         ## how loud, from the first creep to then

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

@export_group("Hero sounds")
@export var arrives_after := 0.0           ## seconds with the engine off: first the quiet, then the note
@export var ghost_after := 0.0
