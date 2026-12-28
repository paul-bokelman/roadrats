class_name ThingsTuning
extends Resource
## What all loose things share: things_tuning.tres. Metres, seconds, kilos.

@export_group("Rolling and lying")
@export var turns_least := 0.8              ## angular damping of what rolls (rolling, it loses about a third of that a second)
@export var turns_most := 0.9               ## and of what doesn't
@export var creeps := 0.2                   ## metres a second: round things roll on at 0.12 for ever by themselves, so slower than this
@export var creeps_for := 1.0               ## for so many seconds, on the ground, is lying still
@export var lays_sooner := 0.35             ## of that, for what becomes ground once it lies (a plank)
@export var kick := 0.75                    ## of his speed, for what he walks into
@export var kick_from := 1.2                ## slower than this he steps over it
@export var kick_up := 1.1
@export var kick_mass := 2.0                ## heavier things fly less far

@export_group("Hitting people")
@export var hits_from := 2.6                ## metres a second it has to come at him
@export var skin := 0.07                    ## metres round him that count
@export var spares := 0.5                   ## seconds before the same thing hits the same man again
@export var back := 0.35                    ## of its speed it bounces back with

@export_group("Knocks")
@export var heard_from := 1.4               ## a change of speed in one step that is heard
@export var loud := 9.0                     ## and this is as loud as it gets
@export var quiet := 0.12                   ## seconds between two sounds
@export var sheds_from := 3.0               ## from here something flies off it
@export var bursts := 1.6                   ## metres a second its pieces fly apart
@export var blamed_within := 0.4            ## metres: a thrown thing this near to one that breaks broke it

@export_group("Inside")
@export var crumbs := 0.3                   ## how much flies from his mouth at a bite, as a knock of 0 to 1
@export var eaten_least := 0.55             ## of its size: what food has shrunk to at its last bite
@export var lies_from := 0.45               ## its up points up less than this: it lies on its side
