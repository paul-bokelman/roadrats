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

@export_group("Rattle")
@export var rattles_from := 0.7             ## its wheels go up and down this fast (metres a second, on average): all of it begins to rattle
@export var rattles_full := 3.2             ## and this fast it rattles as much as it can
@export var rattle_lifts := 0.009           ## metres up and down, at most: only what is drawn
@export var rattle_turns := 0.4             ## degrees

@export_group("Riders")
@export var felt_seconds := 0.1             ## evens out what is felt on the deck
@export var felt_most := 30.0
@export var tosses_from := 9.0              ## the deck is kicked up this hard (metres per second per second): who holds nothing flies
@export var tosses := 0.28                  ## seconds of that he gets as speed upwards
@export var tosses_most := 5.0              ## metres a second, at most
@export var tosses_wait := 0.5              ## seconds until the next
@export var thrown_off_degrees := 60.0      ## tipped further than this, nobody stays on

@export_group("Crashes")
@export var crash_from := 2.5               ## metres a second lost at once, more than any brake can
@export var crash_window := 0.1             ## at once: within so many seconds
@export var crash_wait := 0.6               ## seconds until the next blow counts
@export var crash_tosses_from := 6.0        ## a blow this hard throws who holds on to nothing (tossed)
@export var crash_tosses := 0.3             ## metres a second upwards for each of the blow's

@export_group("Parts that come off")
@export var part_reach := 3.2               ## metres from a blow, or a jolted wheel, that still feel it
@export var part_off_from := 5.0            ## metres a second, as a part feels them, that take it off at once
@export var part_loose_from := 1.5          ## and from here a blow only loosens it
@export var part_flies := 0.3               ## of the blow: how fast it flies away from it
@export var part_fits_within := 0.9         ## metres from its place that a part somebody drags or carries goes back on
@export var part_wobbles := 0.07            ## radians that one about to go shakes
@export var jolt_from := 2.2                ## a spring that pushes so many times what it carries standing is a jolt
@export var jolt_loosens := 0.05            ## of a part's hold, for each time over that
@export var jolt_wait := 0.35               ## seconds until the same wheel is jolted again

@export_group("A wheel that is gone")
@export var hub := 0.45                     ## of the wheel's radius: what that corner stands on then
@export var hub_drag := 1.3                 ## metres per second per second that it ploughs, of what it carries
@export var hub_drag_faster := 1.3          ## and more for each metre a second
@export var hub_grip := 0.35                ## of a tyre's, sideways

@export_group("Soft ground")
@export var soft_drag := 7.0                ## metres per second per second in ground of softness 1
@export var soft_slips := 0.5               ## of the engine's pull that is lost there
@export var soft_sinks := 0.14              ## metres a wheel goes into it
@export var soft_every := 6                 ## steps between two looks at how soft it is
@export var soft_spins := 9.0               ## metres a second that a driven wheel spins in it at most, going nowhere
@export var soft_pushed := 0.4              ## of the drag that is left for each who pushes

@export_group("Pushing it along")
@export var push_speed := 0.9               ## metres a second one person gets it to
@export var push_speed_more := 0.35         ## and every further one adds
@export var push_pull := 0.9                ## metres per second per second that each one adds
@export var push_near := 0.25               ## metres from it that count as hands on it

@export_group("Pushing it back up")
@export var heave_seconds := 1.2            ## one push at a tipped one lasts this long
@export var heave_turns := 0.3              ## radians a second it comes up, for each who pushes
@export var heave_strength := 26.0          ## the most turning force, for each kilo of its weight
@export var heave_until_degrees := 28.0     ## from here it falls onto its wheels by itself
