class_name TigerTuning
extends Resource
## How the tiger moves and what it decides: tiger_tuning.tres. Metres, seconds, radians.

@export_group("Walking")
@export var still := 0.1                ## slower than this it stands and only steps to stand well
@export var creep_speed := 0.45         ## stalking, and in the cage
@export var prowl_speed := 0.95
@export var trot_speed := 2.2
@export var bound_speed := 5.2
@export var bounds_from := 2.6          ## from here on it bounds
@export var gathers := 9.0              ## how fast it speeds up and slows down (metres per second per second)
@export var turn_rate := 3.4            ## radians a second, walking
@export var turn_rate_fast := 6.5
@export var bend_most := 2.4            ## how far its hips can be turned against its chest
@export var bend_rests := 0.25          ## standing, it brings its hips round until they are this straight
@export var hips_rate := 2.6            ## radians a second, that

@export_group("Steps")
@export var stance := Vector3(0.15, 0.385, -0.25)   ## the paws: to the side, fore ones ahead, hind ones behind the middle of its back
@export var narrow := 0.72              ## walking it sets them nearly in one line
@export var stride_slow := 0.5          ## metres in one cycle of all four
@export var stride := 0.86
@export var stride_bound := 1.9
@export var duty := 0.66                ## of a cycle that a paw is down
@export var duty_bound := 0.3
@export var lift := 0.075
@export var lift_bound := 0.15
@export var steps_from := 0.07          ## a foot this far off is moved
@export var step_seconds := 0.24
@export var sinks := 0.035              ## walking
@export var bob := 0.012
@export var bob_bound := 0.06
@export var hunch_bound := 0.38
@export var pitch_bound := 0.16
@export var blade_up := 0.05
@export var blade_goes := 0.34          ## of the way the paw goes
@export var stretches := 1.12           ## a leg, at most

@export_group("Head and tail")
@export var looks_round := 1.45         ## how far its head turns against its chest
@export var looks_up := 0.6
@export var looks_down := 0.75
@export var head_rate := 7.0
@export var eye_most := 0.24
@export var blinks_every := Vector2(1.6, 5.5)
@export var blink_seconds := 0.17
@export var flicks_every := Vector2(1.2, 4.0)      ## an ear, the end of the tail
@export var swish := 0.16               ## of the tail, calm
@export var swish_angry := 0.5
@export var breath := 0.012

@export_group("Leaps")
@export var leap_seconds := 0.55        ## in the air, however far
@export var leap_far := 3.3             ## metres over the ground, at most
@export var leap_up := 2.3
@export var leap_down := 3.5
@export var leap_rises := 0.45          ## how high over the straight line
@export var gathers_seconds := 0.35     ## crouching before one

@export_group("In the cage")
@export var turn_seconds := 2.3         ## turning round in there
@export var turn_seconds_angry := 1.35
@export var lunge_hits := 0.42          ## seconds into the act
@export var ram_hits := 0.38
@export var lunges_every := Vector2(2.2, 4.5)
@export var growls_every := Vector2(3.0, 7.0)
@export var idles_every := Vector2(4.0, 10.0)
@export var lies_share := 0.7           ## of the time, calm
@export var paws_within := 1.7          ## metres from the middle of the cage
@export var warns_seconds := 7.0        ## before it breaks out it goes for the door
@export var eats_seconds := 5.0

@export_group("Out of the cage")
@export var thinks_every := 0.2
@export var swipe_reach := 1.3          ## metres from its chest
@export var stands_off := 1.0           ## nearer than this it backs away, or its head would be in him
@export var finds_within := 1.8         ## metres from him to where it can stand: on a wall he is no safer
@export var swipe_low := 1.15           ## metres his feet may be under its own
@export var swipe_high := 1.5           ## and over them: it rears up
@export var swipe_wide := 1.1           ## radians to each side
@export var swipe_hits := 0.44
@export var swipe_every := 1.9          ## seconds
@export var swipe_push := Vector2(6.0, 3.4)      ## metres a second: away, up
@export var swipe_downs := 2.55         ## seconds: a blow of 60. Enough to scramble away; it kills whom it corners, not whom it touches
@export var barges_from := 0.95         ## metres before its chest: coming out, it bowls over whoever stands there
@export var barge_push := Vector3(1.6, 1.6, 1.0)      ## metres a second: to his side, up, on
@export var swipe_spares := 1.2         ## seconds more until it goes for the same one again
@export var barge_downs := 1.1          ## seconds: he is up again before it has done roaring
@export var pleased_seconds := 1.0      ## it looks after whoever it has just sent flying
@export var pounce_near := 0.9
@export var pounce_far := 3.2
@export var crouch_seconds := 1.0       ## the warning before a pounce
@export var pounce_every := 4.0
@export var kills_within := 0.85        ## metres from where it lands
@export var maul_downs := 6.0           ## seconds, for whoever it kills
@export var maul_kills := 1.3           ## seconds after it lands on him
@export var misses_seconds := 1.1       ## it stands there and has to think
@export var feasts_seconds := 3.5       ## after a kill it leaves the others alone
@export var remembers_hit := 8.0        ## seconds it is after whoever hit it
@export var likes_hitter := 4.0         ## as if he stood so many metres nearer
@export var likes_door := 2.0           ## and whoever is at the door of its cage
@export var likes_same := 1.2           ## and whoever it is after already
@export var meat_smells := 9.0          ## metres
@export var snack_seconds := 4.0        ## a piece of meat outside the cage
@export var chases_from := 2.4          ## nearer than this it prowls, further off it bounds
@export var runs := 11.0                ## behind the truck, when it was thrown off
@export_group("In his eyes", "sees_")
@export var sees_within := 2.2          ## metres: it is this near when all he sees is its face
@export var sees_over := Vector2(0.85, 1.2) ## or stands this near over him, from its middle line: from, until
@export var sees_in := 0.14             ## seconds until then
@export var sees_out := 0.5
@export var sees_at := Vector3(0.0, 0.0, 0.16)     ## what he looks at, from its head bone
@export var sees_from := Vector3(0.1, -0.2, 0.62)  ## and from where, from there
