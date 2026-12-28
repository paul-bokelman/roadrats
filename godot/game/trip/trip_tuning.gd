class_name TripTuning
extends Resource
## The numbers that join a run's rules to the world: trip_tuning.tres. The rules' own are in rules/run_tuning.tres.

@export_group("Telling the rules")
@export var tick := 0.1                     ## seconds between two reports of the truck and the crew
@export var delivers_below := 1.0           ## metres a second: slower than this at the buyer, it is delivered

@export_group("People")
@export var down_told := 1.0                ## seconds the rules hear he lies there, said again as long as he does
@export var beside := Vector3(2.1, 0.4, 1.0)      ## where somebody turns up, from the truck; each slot further back
@export var moving := 2.0                   ## metres a second: faster than this he turns up on the truck instead
@export var at_stop := Vector3(-3.0, 0.1, 9.5)    ## or here in a stop he turns up at; each slot further along
@export var apart := 1.2
@export var arrives_seconds := 12.0         ## that his own machine may take to bring him there, before he counts as left behind
@export var arrived_within := 20.0          ## metres from the truck: he is there

@export_group("The day")
@export var lights_from := 0.85             ## of the day: the truck's light is on from here
@export var day_says: Dictionary[float, String] = {    ## of the day: what the crew reads then, in this order
	0.6: "The sun is getting low.", 0.85: "It is getting dark. The buyer leaves at nightfall.",
}

@export_group("Finds")
@export var loot_within := 70.0             ## metres: a find's loot is laid when the truck or somebody comes this near


static func standard() -> TripTuning:
	return load("res://game/trip/trip_tuning.tres") as TripTuning
