class_name StatueTuning
extends LooseTuning
## How the statue stands, falls, breaks and is heaved back: statue_tuning.tres. What it shares with every loose thing is in
## LooseTuning; its weight and grip are its ThingDef's.

@export_group("Top-heavy")
@export var mass_middle := Vector3(0.0, 1.3, 0.0)     ## where its weight is, from the middle of its foot: high, so a bend tips it before it slides
@export var stands_from := 0.94             ## its up points up at least so much: it stands
@export_group("On the trailer")
@export var stands_at := Vector3(0.0, 0.0, -0.1)       ## the middle of its foot, seen from the middle of the planks; it faces the truck
@export_group("Blows")
@export var blow_from := 0.3                ## metres a second lost in one step: a blow, or still the same one
@export var blow_steps := 6                 ## at most
@export var blow_gap := 0.06                ## seconds after a blow before the next can begin
@export var tumbles := 0.5                  ## seconds: blows that follow each other this closely are one fall, and add up
@export var knock_every := 0.4              ## seconds between two blows that count
@export var cracks_from := 1.6              ## a change of speed that is heard and seen (metres a second)
@export var breaks_from := 8.0              ## that snaps a piece off, the blows of one fall added up: a ledge of 2 m (9.5), not a step of half a metre (4.2) or toppling where it stands
@export var breaks_two_from := 13.0         ## and two: from 3 m or more
@export var struck_from := 110.0            ## hit by something (Hits: kilos times metres a second), it cracks
@export var struck_breaks := 190.0          ## and a piece comes off: a boulder thrown hard, a truck's corner
@export var fall_seconds := 0.3             ## off the rig, it lands so much later
@export var fall_breaks_from := 4.0         ## metres a second the rig did as it fell off: a piece snaps. Slower, it only cracks
@export var fall_breaks_two_from := 14.0    ## and two
@export var reaches := 0.75                 ## metres from a blow to the piece it takes; further, the next in order goes
@export var flies := 1.8                    ## metres a second a piece leaves it with
@export_group("Heaved back up")
@export var heave_within := 6.0             ## metres from its place on the deck
@export var heave_seconds: PackedFloat32Array = [6.0, 2.5, 1.8, 1.4]      ## for the whole way, by how many heave: one alone, two, three, four
@export var heave_high := 0.6               ## metres over the straight way there
@export var heave_reach := 3.5              ## metres from his eyes to its middle: from anywhere beside it, standing or lying
@export var reach_height := 1.0             ## its middle, from its foot
@export var helpers_within := 3.0           ## metres: whoever stands this near lends a hand
@export_group("What it costs them")
@export var tires_heaving: PackedFloat32Array = [0.35, 0.1, 0.06, 0.04]      ## of his strength, for each of them, for the whole way: with a friend it costs each a third of what it costs alone. (Dragging and carrying cost as any heavy thing: PlayerStrength)
