class_name RideNumbers
extends Resource
## What everything that rolls and is ridden has in common: springs, tyres, what riders feel. TruckTuning and TrailerTuning
## add their own. Metres, seconds, kilos; forces as metres per second per second, so they don't depend on its weight.

@export_group("Springs")
@export var droop := 0.16                   ## how far a wheel hangs down when nothing carries it
@export var bump := 0.16                    ## and how far up it goes
@export var damping := 0.38                 ## 1: no bounce at all
@export var stop_stiffness := 5.0           ## at the end of the way up, so many times as stiff

@export_group("Grip")
@export var grip := 1.05                    ## of a wheel's load, on ground with friction 1
@export var grip_sliding := 0.8             ## of that, once it slides
@export var slides_from := 2.5              ## sideways
@export var grip_handbrake := 0.5           ## of the rear wheels, sideways
@export var grip_answer := 0.35             ## how much of its sideways speed a wheel kills in one step
@export var roll_height := 0.35             ## how far up to its middle the ground pushes: 1 never leans
@export var hold_speed := 0.6               ## slower than this, brakes hold it on a slope
@export var stands_below := 0.15            ## and slower than this, a braked wheel holds on to the spot it stands on
@export var stands_spring := 60.0           ## how hard it pulls back to it, for each metre
@export var stands_answer := 0.1            ## its grip_answer meanwhile, at least
@export var stands_most := 0.1              ## metres: pushed further than this, it slides and stands somewhere else

@export_group("Riders")
@export var felt_seconds := 0.1             ## evens out what is felt on the deck
@export var felt_most := 16.0
@export var thrown_off_degrees := 60.0      ## tipped further than this, nobody stays on

@export_group("Crashes")
@export var crash_from := 2.5               ## metres a second lost at once, more than any brake can
@export var crash_window := 0.1             ## at once: within so many seconds
@export var crash_wait := 0.6               ## seconds until the next blow counts

@export_group("Pushing it along")
@export var push_speed := 0.9               ## metres a second one person gets it to
@export var push_speed_more := 0.35         ## and every further one adds
@export var push_pull := 0.9                ## metres per second per second that each one adds
@export var push_near := 0.25               ## metres from it that count as hands on it

@export_group("Pushing it back up")
@export var heave_seconds := 1.2            ## one push at a tipped one lasts this long
@export var heave_turns := 0.15             ## radians a second it comes up, for each who pushes
@export var heave_strength := 26.0          ## the most turning force, for each kilo of its weight
@export var heave_until_degrees := 28.0     ## from here it falls onto its wheels by itself
