class_name HandsTuning
extends Resource
## What everybody's hands can do: hands_tuning.tres. Metres, seconds, kilos.

@export_group("Reaching")
@export var beside := 0.16                  ## metres beside where he looks that a small thing still counts
@export var tiny := 0.16                    ## and something smaller than this counts from farther still
@export var aim_width := 0.32               ## and that a friend does
@export var takes_from := 2.3               ## metres from his eyes
@export var slack := 1.5                    ## the host allows this much more: a friend is shown a moment late

@export_group("Carrying")
@export var slow_per_kilo := 0.018          ## of his speed
@export var slowest := 0.55
@export var too_small := 0.75               ## of his size: under this he holds only what fits in one hand
@export var put_down := 1.0                 ## metres a second it leaves his hands when he only lets go

@export_group("Throwing")
@export var tap := 0.18                     ## seconds: shorter is a click
@export var throw_seconds := 1.1            ## from there to all he has
@export var throw_soft := 4.2               ## metres a second, hardly wound up, for something of throw_mass
@export var throw_hard := 16.0
@export var throw_up := 1.9
@export var throw_mass := 2.5               ## heavier things leave his hands slower
@export var throw_lightest := 0.8
@export var throw_most := 24.0              ## the host lets nothing fly faster

@export_group("Heavy things")
@export var stiffness := 16.0
@export var most_speed := 9.0
@export var most_spin := 9.0
@export var lift_height := 0.42             ## metres under what hangs between two
@export var lift_slow := 0.7                ## their speed
@export var drag_speed := 1.5               ## what one drags of drag_mass
@export var drag_mass := 60.0
@export var drag_slow := 0.45               ## his own speed
@export var drag_spin := 1.6
@export var end_slack := 0.15               ## metres one may stray from his end before it pulls at him
@export var end_pull := 34.0
@export var slips_at := 1.5                 ## metres it is out of his reach
@export var slips_after := 0.35             ## for so long
@export var heave_seconds := 0.6            ## the other has this long to throw his end, too

@export_group("Friends")
@export var haul_arm := 0.6                 ## metres before him that he holds him
@export var haul_breaks := 3.4
@export var haul_speed := 5.5
@export var haul_force := 60.0              ## metres a second, per second
@export var haul_lift := 0.6                ## he holds a limp one this high over his own feet
@export var haul_under := 0.14              ## or, where he doesn't fit there, this high: in at the door of the cage
@export var haul_small := 0.75              ## and one who is awake but small
@export var haul_slow := 0.6
@export var haul_legs := 0.8                ## one who floats he has by the legs: his feet are this high over his own
@export var haul_tied := 1.3                ## and if he floats himself, he hangs this high over whoever he has hold of
@export var fling_soft := 3.5               ## metres a second he throws him
@export var fling_hard := 8.0
@export var fling_down := 1.2               ## seconds he is down after it, at least

@export_group("Fists")
@export var punch_reach := 1.75
@export var punch_seconds := 0.7            ## to draw all the way back
@export var punch_every := 0.34
@export var punch_lands := 0.1              ## seconds until it gets there
@export var punch_blow := 62.0              ## all he has, in kilos times metres a second
@export var shove := 3.6                    ## metres a second a click gives a friend
@export var shove_thing := 40.0             ## and a thing, in kilos times metres a second
@export var swing_every := 0.65

@export_group("Knocked down")
@export var hit_floors := 26.0              ## a blow is kilos times metres a second: from here it floors him
@export var hit_most := 180.0               ## nothing is harder than this
@export var down_least := 1.0               ## seconds
@export var down_most := 8.0
@export var bonk_from := 3.0                ## a lighter one makes him stagger, from here
@export var bonk_push := 3.0                ## metres a second it gives him, at most
@export var flies_least := 2.5              ## and what floors him
@export var flies_most := 9.0

@export_group("Using")
@export var drink_seconds := 1.6
@export var bites := 1.4
@export var gulp := 0.55                    ## a pill

@export_group("Holding on")
@export var rail_reach := 1.25              ## metres from his eyes before his hand slips
@export var rail_hangs := 0.85              ## and with nothing under him he hangs this far from it: his friends see him
