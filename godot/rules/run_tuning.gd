class_name RunTuning
extends Resource
## Every number the rules of a run use: run_tuning.tres. Set for a run of about 15 minutes with stops some 1,500 m apart.
## Shares go from 0 to 1. Seconds are the run's own.

@export_group("Road")
@export var stop_reach: float                ## metres before and after a stop that count as being there
@export var event_near: float                ## metres from a road event within which the end screen names it
@export var tell_seconds: float              ## how often the others hear of what only creeps: gas, heat, hunger, the way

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

@export_group("Heat")
@export var heat_per_second: float           ## share a second at full throttle in the morning; half throttle gives a quarter
@export var day_heat: float                  ## times that, once the day is at its hottest
@export var day_seconds: float               ## on the road until the day is at its hottest
@export var cool_driving: float              ## share a second lost while driving
@export var cool_resting: float              ## the same with no throttle, or with the engine cut out
@export var steams_at: float                 ## share from which it steams
@export var restarts_at: float               ## share to which a boiled engine must cool before it runs again
@export var water_cools: float               ## share one pour of water takes away

@export_group("Damage")
@export var hit_free: float                  ## metres a second the truck can hit something with and not be hurt
@export var hit_damage: float                ## share of damage for each metre a second above that
@export var repair_share: float              ## damage one paid repair takes away
@export var parts: Array[StringName]         ## what falls off, in this order, evenly over the damage it can take

@export_group("Tiger")
@export var hunger_at_start: float           ## share it sets off with
@export var hunger_per_second: float         ## share a second, from setting off
@export var meat_feeds: float                ## hunger one piece of meat takes away
@export var restless_at: float               ## hunger from which it growls
@export var angry_at: float                  ## hunger from which it shakes the cage
@export var stays_seconds: float             ## how long meat keeps it in a cage whose door is open
@export var notices_seconds: float           ## how long it takes to walk out when somebody opens the door

@export_group("Cage")
@export var straps: int                      ## that hold the cage on the deck
@export var strap_seconds: float             ## of shaking until one strap comes off
@export var strap_crash: float               ## metres a second a crash takes off the truck or the trailer, from which it tears a strap
@export var strap_batter: float              ## the same for what runs into the trailer: cattle, a dust devil
@export var strap_spared: float              ## seconds after a torn strap in which no blow tears another
@export var blow_angers: float               ## hunger, as good as: a torn strap, or sliding off
@export var cage_hit_free: float             ## metres a second the cage can be knocked with and not be hurt
@export var cage_hit_damage: float           ## share of damage for each metre a second above that
@export var break_damage: float              ## damage to the cage when the tiger breaks the door
@export var damage_weakens: float            ## a wrecked cage breaks open at this much less hunger than a whole one
@export var cargo_left_metres: float         ## the truck this far from a cage it lost, with the tiger in it, fails the run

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

@export_group("Score")
@export var points_mood: Array[int]          ## the tiger calm, restless, angry, out
@export var points_cage: int                 ## an unbroken cage with the tiger in it; less by its damage
@export var points_crew: int                 ## everybody alive; a share for part of them
@export var points_truck: int                ## a whole truck; less by its damage
@export var points_time: int                 ## for arriving within fast_seconds, down to none at slow_seconds
@export var fast_seconds: float
@export var slow_seconds: float
@export var ranks: Array[int]                ## the least points for each of RunEnding.RANKS, worst first


static func standard() -> RunTuning:
	return load("res://rules/run_tuning.tres") as RunTuning


func pill_lasts(pill: StringName) -> float:
	return pill_seconds_of.get(pill, pill_seconds)
