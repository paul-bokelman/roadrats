class_name StopsTuning
extends Resource
## What happens at the stops by itself: the pump that blows up, the buyer's plane. Metres, seconds, metres a second.

@export_group("The pump blows up")
@export var pump_blows_from := 4.0          ## the truck or its trailer touches it this fast: a run, not a parking nudge
@export var pump_touch := 0.4               ## metres round the pump that count as touching it
@export var blast_reach := 9.0              ## nobody further off feels it
@export var blast_blow := 170.0             ## on a person right at it, in kilos times metres a second (a full punch is 62)
@export var blast_throws := 9.0             ## a loose thing right at it flies off this fast
@export var blast_knock := 18.0             ## what it counts as for a truck right at it: a crash at this speed, there
@export var blast_push := 6.0               ## and how fast its body is shoved away, and up
@export var blast_flings := 11.0            ## metres a second somebody right at it is thrown, on top of the blow
@export var burns := 20.0                   ## how long the fire lasts

@export_group("The buyer's plane leaves")
@export var plane_strip := 9.0              ## in front of the stop's middle: the line it takes off along
@export var plane_heads := 1.0              ## 1: it takes off towards +x, back up the valley over the road the crew came down (clear on every road tried). -1: onward, where the valley's end wall stands
@export var plane_taxi := 5.0               ## as fast as it rolls there
@export var plane_run := 16.0               ## metres along the strip before its wheels leave the ground
@export var plane_pulls := 9.0              ## metres a second more, every second, once it is on the strip
@export var plane_fastest := 42.0
@export var plane_climbs := 0.45            ## metres up for each metre on
@export var plane_drifts := 0.15            ## metres towards the road (+) or away from it for each metre on
@export var plane_gone := 300.0             ## metres away: too small to see, it is hidden

@export_group("The wreck on the pole comes down")
@export var wreck_falls_from := 3.0         ## the truck or its trailer hits the scrapyard's sign pole this fast
@export var wreck_falls_for := 1.2          ## seconds from the pole to the ground
@export var wreck_reach := 2.6              ## metres round where it lands: whoever stands there is floored
@export var wreck_blow := 150.0             ## see Hits
@export var wreck_shoves := 5.0             ## metres a second: how he is thrown clear
