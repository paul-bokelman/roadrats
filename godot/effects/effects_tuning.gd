class_name EffectsTuning
extends Resource
## What beer and the pills do, in numbers: effects_tuning.tres. How long they last is the rules' (rules/run_tuning.tres).

@export_group("Beer: his hands and feet")
@export var beer_comes := 16.0              ## seconds from sober to as drunk as can be; a bottle is a quarter of that
@export var beer_goes := 4.0                ## and back, when food sobers him up
@export var answers := Vector2(26.0, 4.6)   ## how quickly steps and the wheel answer: sober, and full of beer
@export var settles := Vector2(1.0, 0.34)   ## and how well they stop there: 1 at once, less overshoots
@export var wheel_wanders := 0.62           ## of the whole way round: how far the wheel goes off by itself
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
@export var hiccup_jump := 0.13             ## he is taller by this share, for a moment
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
@export_group("Small")
@export var small_size := 0.5
@export var small_stretch := 0.23           ## metres: in the cab he cranes his neck, and just sees the road over the dashboard
@export var small_speed := 0.85               ## besides the short legs that Player gives him
@export var small_seconds := 1.4            ## to shrink, and to grow again
@export var small_pitch := 1.55
@export var giants_pitch := 0.78            ## everybody else, as he hears them
@export_group("Float")
@export var float_first := 1.5              ## seconds until his feet leave the ground
@export var float_seconds := 30.0
@export var float_speed := 0.5              ## metres a second, up
@export var float_treads := 2.4             ## metres a second his legs run, on nothing
@export var float_leans := 0.22             ## radians
@export var float_rolls := 0.05
@export_group("Places")
@export var places_first := 5.0             ## seconds until the first time
@export var places_every := 18.0
@export var places_times := 3
@export var places_reach := 14.0            ## metres: from the cab to the cage
@export var places_warns := 1.1             ## seconds he swells before
@export var places_swells := 0.3            ## of his height
@export var places_planks := -1.0           ## metres along the truck: where the tiger stands if he sat in the cab
@export_group("Strange")
@export var strange_seconds := 3.0          ## until everything is as wrong as it gets
@export var strange_hue := 2.5              ## radians round the colour wheel
@export var strange_hue_more := 0.9         ## and back and forth
@export var strange_wanders := 14.0         ## seconds there and back
@export var strange_swims := 0.0035         ## of the screen
@export var strange_low := 0.8              ## the pitch of everything
@export var strange_bends := 0.16           ## and how far that goes up and down
@export_group("Strange: the second tiger")
@export var tiger_first := 5.0              ## seconds until it is there
@export var tiger_again := 9.0              ## and again, after it has gone
@export var tiger_far := 9.0                ## metres, on the ground
@export var tiger_road := 48.0              ## metres ahead of whoever drives
@export var tiger_stares := 1.6             ## seconds
@export var tiger_walks := 2.3              ## metres a second
@export var tiger_strikes := 1.35           ## from this near
@export var tiger_floors := 1.5             ## seconds he lies there
@export var tiger_push := Vector2(3.4, 2.4) ## metres a second he throws himself back, and up
@export_group("Reduce screen wobble")
@export var steady_sway := 0.12             ## of the camera's motion that is left
@export var steady_double := 0.35           ## of the second picture's distance
