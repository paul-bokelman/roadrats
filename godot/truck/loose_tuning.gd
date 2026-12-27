class_name LooseTuning
extends Resource
## How loose things ride: loose_tuning.tres.

@export var feels := 1.12            ## how much of the truck's braking, bends and bumps it gets: 1 is what is true
@export var lifts_most := 9.0        ## bumps lift it no harder than this (metres per second per second)
@export var wakes_at := 3.0          ## at rest it doesn't notice anything gentler
@export var over_edge := 0.1         ## metres its middle is past the truck's side before it has left
@export var push_force := 1500.0     ## of somebody walking into it, newtons
@export var push_speed := 1.1        ## and how fast it goes then, at most
@export var heard_from := 1.6        ## a change of speed in one step that is heard
