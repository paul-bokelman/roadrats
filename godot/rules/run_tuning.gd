class_name RunTuning
extends Resource
## Every number the rules of a run use: run_tuning.tres. Set for a run of 15 to 20 minutes on a road of about 4,500 m.
## Shares go from 0 to 1. Seconds are the run's own.

@export_group("Road")
@export var stop_reach: float                ## metres before and after a stop that count as being there
@export var event_near: float                ## metres from a road event within which the end screen names it
@export var tell_seconds: float              ## how often the others hear of what only creeps: gas, the day, the way

@export_group("Crew")
@export var max_crew: int
@export var left_metres: float               ## farther from the truck than this on foot, somebody is left behind
@export var caught_up_metres: float          ## nearer than this, he no longer is
@export var all_dead_seconds: float          ## with nobody alive, everybody is back at the truck after this

@export_group("Gas")
@export var tank: float                      ## litres in a full tank, and what the run starts with
@export var gas_per_metre: float             ## litres for every metre driven
@export var gas_per_second: float            ## litres a second at full throttle, on top; half throttle takes a quarter
@export var can_litres: float                ## in a gas can
@export var pump_litres: float               ## one paid unit at the pump
@export var coughs_below: float              ## share of a tank from which the engine coughs

@export_group("Day")
@export var day_seconds: float               ## on the road from midday until nightfall, when the buyer leaves

@export_group("Truck")
@export var parts: Array[StringName]         ## what can come off it and go back on

@export_group("Statue")
@export var ropes: int                       ## that hold it when the run starts
@export var ropes_most: int                  ## more than these can't be tied over it
@export var statue_pieces: Array[StringName] ## what can snap off it, in the order the buyer looks at them

@export_group("Money")
@export var cash: int                        ## the wad at the start
@export var prices: Dictionary[StringName, int]                 ## dollars for one of each
@export var sells: Dictionary[StringName, PackedStringArray]    ## kind of stop: what it sells

@export_group("Bad decisions")
@export var beers_most: int                  ## more than these change nothing but the time
@export var beer_seconds: float              ## until one beer has worn off
@export var beer_tough: float                ## tougher by this share with every beer
@export var pill_seconds: float              ## how long one works
@export var pill_seconds_of: Dictionary[StringName, float]      ## those that last another time
@export var pills: Array[StringName]         ## what a pill can do; each is a PillDef in effects/defs
@export var pills_for_two: Array[StringName] ## of those: nothing happens without somebody else

@export_group("What the buyer pays")
@export var pay_body: int                    ## dollars for the statue itself
@export var pay_piece: int                   ## for each piece still on it; half for one brought along loose
@export var pay_daylight: int                ## for arriving at midday, down to none at nightfall
@export var ranks: Array[int]                ## the least dollars for each of RunEnding.RANKS, worst first


static func standard() -> RunTuning:
	return load("res://rules/run_tuning.tres") as RunTuning


func pill_lasts(pill: StringName) -> float:
	return pill_seconds_of.get(pill, pill_seconds)
