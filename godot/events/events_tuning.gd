class_name EventsTuning
extends Resource
## The numbers of the road events. Change them in events_tuning.tres.

@export_group("When")
@export var stampede_from := 230.0          ## metres before its middle that the truck sets it off
@export var devil_from := 190.0
@export var wakes_at := 110.0               ## metres from the bridge's middle: farther off it hangs still and costs nothing

@export_group("Stampede")
@export var cattle := 50                    ## the mass; the strays before it and the calf behind it come on top
@export var strays := 3
@export var herd_pace := 8.0                ## metres a second: what the gallop is drawn for
@export var herd_long := 62.0               ## metres from the first of the mass to the last
@export var herd_wide := 6.2                ## metres to each side of its way: wider than what can be driven on
@export var cow_mass := 500.0
@export var cow_slows := 4.5                ## metres a second that one of them takes from the rig at most
@export var steps_aside := 4.2              ## metres a second, when something is in its way
@export var sees_ahead := 9.0               ## metres
@export var minds_to := 3.5                 ## metres a second: a rig no faster than this is run round by every one of them, and never hit
@export var blind_from := 9.0               ## and from this on none gets out of its way in time
@export var herd_drifts := Vector2(3.0, 14.0)     ## metres a second, and metres at most, that the whole herd comes over to a rig that leaves the road
@export var stubborn := 0.2                 ## the part of them that hardly steps aside
@export var tramples := 95.0                ## a blow (Hits): over a punch

@export_group("Dust devil")
@export var devil_seconds := 38.0
@export var devil_races := 20.0             ## metres a second, across the desert towards the rig
@export var devil_swoops := 8.0             ## and over it, against the rig's own speed
@export var devil_keeps_up := 9.0           ## metres a second of the rig's speed that it goes along with: a rig faster than this and its swoop together gets away
@export var devil_turns := 0.8              ## radians a second: it overshoots and comes round again
@export var devil_reach := 13.0             ## metres from its middle that it pulls
@export var devil_catches := 4.5            ## metres: somebody who holds on to nothing goes up
@export var devil_carries := 2.3            ## seconds
@export var devil_height := 5.8             ## metres up, then it drops him
@export var devil_shoves := 9000.0          ## newtons on the trailer, at the strongest place
@export var devil_twists := 14000.0         ## newton metres
@export var devil_shakes := 1.6             ## metres a second: a gust's knock on a ride that stands (Ride.knock)
@export var devil_meets := 0.032            ## and so much of the square of the ride's own speed on top: under what a rope feels (4.5) at 9 m/s, 8.8 at 15
@export var devil_hardest := 9.5            ## metres a second: no gust knocks harder (a wheel comes off at 10)
@export var devil_takes := 7                ## things at once
@export var devil_lifts := 30.0             ## kilos: nothing heavier

@export_group("Bridge")
@export var plank_sound := Vector2(0.95, 1.5)     ## what a plank bears: from, to
@export var plank_weak := Vector2(0.62, 0.78)     ## the cracked and the halved
@export var wheel_strain := 0.34                  ## a wheel at a walk
@export var speed_strain := 0.0085                ## and this much more by the square of its speed
@export var brakes_from := 3.2                    ## metres per second per second: braking harder than this
@export var brake_strain := 0.12                  ## strains it so much more for each
@export var fold_strain := 0.6                    ## for each radian the trailer stands across, over 0.3
@export var run_strain := 0.66                    ## somebody running
@export var land_strain := 0.9                    ## or coming down on it
@export var wheel_wait := 0.12                    ## seconds until it gives
@export var foot_wait := 0.3
@export var sway_beat := 1.9                      ## radians a second
@export var sway_calms := 0.16
@export var sway_lean := 0.03                     ## radians for each metre that the truck stands beside the middle
@export var sway_speed := 0.013                   ## by how fast it goes
@export var sway_most := 0.085                    ## radians
