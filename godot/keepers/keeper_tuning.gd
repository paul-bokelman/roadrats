class_name KeeperTuning
extends Resource
## How the keepers behave: metres, seconds, metres a second.

@export var height := 1.45
@export var radius := 0.27
@export var gravity := 18.0
@export var acceleration := 22.0
@export var wakes := 45.0                   ## nobody nearer: he stands still, and costs nothing

@export_group("The lot")
@export var lot := Rect2(-18.0, -14.0, 36.0, 27.0)      ## of the stop (x, z; the road is at +z): he never leaves it
@export var cell := 0.4                     ## of the map he finds his way with

@export_group("Calm")
@export var looks_from := 7.0               ## he turns to whoever is this near
@export var talks_from := 3.6
@export var waves_from := 5.0                ## whoever pays from further off (at the pump) is waved at: a finger is not seen
@export var talks_every := Vector2(7.0, 15.0)
@export var talks_for := 1.4
@export var watches_for := Vector2(3.5, 5.5)     ## seconds he looks at whoever is there (or straight ahead)
@export var works_for := Vector2(3.0, 4.5)       ## and then has turned away to his work
@export var looks_away := 2.1               ## radians he turns for it, to one side and then the other
@export var looks_down := -0.3              ## and where his head is then
@export var turns := 5.0                    ## how fast he turns, a second
@export var wipes_every := Vector2(4.0, 9.0)
@export var wipes_for := 2.6
@export var counters: Dictionary[StringName, float] = {&"gas_station": 1.0, &"diner": 1.06, &"stall": 0.84}   ## how high the one before him is
@export var stands_up: Dictionary[StringName, float] = {&"gas_station": 0.48, &"diner": 0.48, &"stall": 0.48}    ## on a crate on its end, to see over it
@export var sweepers: Array[StringName] = [&"scrapyard"]        ## who has no counter sweeps

@export_group("What he sees")
@export var eyes := 1.35                    ## metres over his feet
@export var sees_far := 16.0
@export var sees_wide := 62.0               ## degrees to either side of where he faces

@export_group("Angry")
@export var shouts_for := 1.0               ## seconds he points and shouts before he comes
@export var shouts_leans := 0.22            ## radians forward, while he does
@export var punch_minds := 1.4              ## a blow by hand from here on is a fist (a shove is 1.3, all he has 2)
@export var punched_flies := 4.0            ## metres a second it sends him
@export var carries_off := 8.0              ## metres from where a thing of his lay: seen with it further off, he minds
@export var angry_for := 20.0
@export var walk_speed := 2.4
@export var chase_speed := 4.5              ## somebody who runs gets away, somebody who walks doesn't
@export var fury := 0.1                     ## and so much faster each time he has been floored
@export var fury_most := 3
@export var swing_from := 1.55              ## metres between them when he lets fly
@export var swing_reach := 2.0             ## and that the broom reaches
@export var swing_wide := 0.35              ## the cosine of how far to the side it still hits
@export var swing_height := 1.1             ## not whoever is this much higher or lower (on the truck)
@export var swing_winds := 0.34             ## seconds before it lands
@export var swing_rests := 0.9
@export var swing_blow := 34.0              ## see Hits
@export var gloats := 2.2                   ## seconds he stands over whom he hit
@export var spares := 1.4                   ## and lets him run, once he is up
@export var vents := 6.0                    ## a hit takes so many seconds off his anger
@export var shakes := 1.2                   ## and at the edge of the lot before he looks again

@export_group("Knocked about")
@export var shove_speed := 3.2
@export var stagger_for := 0.45
@export var down_for := 2.4
@export var tumble_drag := 7.0
@export var truck_hits_from := 3.0
@export var mass := 60.0
@export var falls_most := 6.0               ## metres under his post: he is put back there

@export_group("The buyer")
@export var peers_from := 1.5               ## metres from the cargo's middle
@export var peers_at := 1.2                 ## how high up it he looks
@export var peers_for := 4.5
@export var leans := 0.3                    ## radians
@export var aside := 1.45                   ## metres beside the last one in the photo


static func standard() -> KeeperTuning:
	return preload("res://keepers/keeper_tuning.tres")
