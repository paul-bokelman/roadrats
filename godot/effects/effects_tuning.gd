class_name EffectsTuning
extends Resource
## What beer and the pills do, in numbers: effects_tuning.tres. How long they last is the rules' (rules/run_tuning.tres).

@export_group("Beer: his hands and feet")
@export var beer_comes := 16.0              ## seconds from sober to as drunk as can be; a bottle is a quarter of that
@export var beer_goes := 4.0                ## and back, when food sobers him up
@export var answers := Vector2(26.0, 4.6)   ## how quickly steps and the wheel answer: sober, and full of beer
@export var settles := Vector2(1.0, 0.34)   ## and how well they stop there: 1 at once, less overshoots
@export var wheel_answers := Vector2(26.0, 3.1)        ## the same at the wheel
@export var wheel_settles := Vector2(1.0, 0.26)
@export var wheel_wanders := 0.8            ## of the whole way round: how far the wheel goes off by itself
@export var wheel_seconds := 4.6            ## there and back
@export var look_answers := Vector2(60.0, 13.0)       ## the same for his eyes
@export var look_settles := Vector2(1.0, 0.5)
@export var aim_drifts := 0.055             ## radians his hands and eyes wander off, at most
@export var stumbles_from := 0.5            ## as drunk as this he stumbles
@export var stumble_every := 7.0            ## seconds
@export var stumble_seconds := 0.55
@export var stumble_shove := 0.95           ## of a walk, sideways
@export var falls_over := 0.3              ## the chance that a stumble at full strength puts him on his back
@export var fall_seconds := 1.0
@export_group("Beer: what he sees")
@export var sway_roll := 0.105              ## radians the horizon rolls, at most
@export var sway_pitch := 0.022
@export var sway_aside := 0.07              ## metres
@export var sway_seconds := 5.2             ## one way and back
@export var sees_double := 0.034            ## of the screen's width between the two pictures, at most
@export var second_picture := 0.44          ## how strong the other one is
@export var lids_from := 0.6                ## as drunk as this his lids get heavy
@export var lids_heavy := 0.16              ## of the screen
@export_group("Beer: what friends see and hear")
@export var leans := 0.24                   ## radians
@export var hiccup_every := 6.5
@export var hiccup_seconds := 0.2
@export var hiccup_pitch := 1.75
@export var beer_pitch := 0.82              ## his voice, full of beer
@export var beer_wobble := 0.085            ## up and down, of its pitch
@export var wobble_seconds := 1.9
@export_group("Beer: passing out")
@export var out_after: Array[float] = [11.0, 40.0]     ## seconds after the bottle that made him as drunk as can be
@export var out_walks := 2.3                ## seconds he walks on with his eyes shut
@export var out_walks_riding := 1.15        ## the same on the truck
@export var out_sits := 2.0                 ## at the wheel he only nods off
@export var out_pace := 0.75                ## of a walk
@export var out_lies := 1.5                 ## seconds on his back
@export var out_pitch := 0.62               ## what he mumbles
@export var peep := 0.42                    ## how far one look opens his eyes on the way
@export_group("Legs")
@export var legs_warm_up := 2.2             ## seconds in which they twitch
@export var legs_aside := 0.7               ## how much he can still steer them
@export var legs_gas := 1.0
@export var legs_drum := 0.014              ## radians his head nods with his feet, in the cab
@export var legs_bobs := 0.028              ## metres it goes up with every beat
@export var legs_beat := 13.0               ## radians a second: half a turn is one foot on the floor
@export var legs_thump := 0.35              ## how hard, 0 to 1
@export_group("Small")
@export var small_size := 0.5
@export var small_stretch := 0.23           ## metres: in the cab he cranes his neck, and just sees the road over the dashboard
@export var small_speed := 0.85               ## besides the short legs that Player gives him
@export var small_seconds := 1.4            ## to shrink, and to grow again
@export var small_pitch := 1.55
@export var giants_pitch := 0.78            ## everybody else, as he hears them
@export_group("Float")
@export var float_speed := 0.35             ## metres a second, up
@export var float_leans := 0.22             ## radians
@export var float_rolls := 0.05
@export var shadow_wide := Vector2(1.25, 0.5)         ## metres across the shadow straight under him: at the ground, and high up
@export var shadow_least_at := 9.0          ## metres up
@export_group("Places")
@export var places_after := 4.0             ## seconds
@export var places_reach := 25.0            ## metres
@export var places_warns := 1.6             ## seconds he swells before
@export var places_swells := 0.3            ## of his height
@export var places_blink := 0.4             ## seconds until they see where they are
@export var places_flash := 0.25            ## of white, for whoever took the pill
@export var places_staggers := 0.7          ## seconds both need to find their feet
@export var places_leans := 0.42            ## radians, at first
@export var places_step := 0.5              ## of a walk, for the first third of that
@export var places_puff := Vector2(0.55, 1.0)         ## how big the dust is: a friend's, the tiger's
@export var places_planks := -1.0           ## metres along the truck: where the tiger stands if he sat in the cab
@export_group("Strange")
@export var strange_comes := 9.0            ## seconds until it is at its worst
@export var strange_goes := 14.0            ## seconds before the end it begins to ease off
@export var strange_each := 9.0             ## seconds from one set of colours to the next
@export var strange_hues: Array[float] = [2.3, -1.9, 3.0, -2.6, 1.6]       ## radians round the colour wheel
@export var strange_tones := 7.0            ## the steps left between dark and light
@export var strange_flat := 0.6             ## how much of the picture is in those steps
@export var strange_breathes := 0.35        ## of the colours' strength, more and less
@export var strange_swims := 0.0035         ## of the screen
@export var strange_low := 0.76             ## the pitch of everything
@export var strange_bends := 0.18           ## and how far that goes up and down
@export var strange_echo := 0.3
@export_group("Reduce screen wobble")
@export var steady_sway := 0.12             ## of the camera's motion that is left
@export var steady_double := 0.35           ## of the second picture's distance
