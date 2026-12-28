class_name LooseTuning
extends Resource
## How loose things ride: loose_tuning.tres.

@export var feels := 1.12            ## how much of the ride's braking, bends and bumps it gets: 1 is what is true
@export var lifts_most := 30.0       ## bumps lift it no harder than this (metres per second per second): more than gravity, it leaves the planks
@export var tossed := 0.8            ## of what a kick of the deck gives (Ride.tossed): 1 is all of it
@export var wakes_at := 3.0          ## at rest it doesn't notice anything gentler
@export var over_edge := 0.1         ## metres its middle is past the side before it has left
@export var push_force := 1500.0     ## of somebody walking into it, newtons
@export var push_speed := 1.1        ## and how fast it goes then, at most
@export var heard_from := 1.6        ## a change of speed in one step that is heard
@export var loud := 9.0              ## and this is as loud as it gets
@export var hits_from := 1.0         ## slower than this the ride brushes it past nothing (metres a second)
@export var bounces := 0.15          ## off what knocks it off
@export var pops_up := 3.0           ## metres a second
@export var loose_seconds := 0.35    ## and nothing it rode on touches it for so long
