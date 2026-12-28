class_name LashingTuning
extends Resource
## How ropes hold a load, work loose and look: lashing_tuning.tres.

@export_group("Tying")
@export var reaches := 2.6                  ## metres along the deck from the load to a pair of anchors that a rope still spans
@export var upright := 0.94                 ## how far over it may lean and still be tied (the cosine)
@export var still := 0.5                    ## metres a second over the deck: slower, it can be tied
@export var holds_fully := 2                ## so many tight ropes and it doesn't move at all
@export_group("Working loose")
@export var steps := 5                      ## of looseness that everybody is told
@export var works_slow := 0.5               ## seconds: what the ride does more slowly than this is no jolt (a bend, braking, a slope) and works nothing loose
@export var works_from := 3.0               ## metres per second per second that the ride jerks: gentler, a rope stays as it is
@export var works_rate := 0.024             ## looser each second for every metre per second per second over that
@export var works_most := 6.5               ## and no jerk counts for more than this here: one rock is not a minute of ruts (the hardest are jolts_from's)
@export var works_moving := 1.0             ## metres a second: slower, nothing works loose
@export var jolts_from := 14.0              ## one jerk this hard and a rope slips at once: a washout or a rock taken flat out
@export var jolt_slips := 0.25              ## so much looser for every metre per second per second over that
@export var jolt_every := 1.0               ## seconds between two that count
@export var crash_from := 4.5                ## metres a second the ride loses at once (a crash, a gust's or a cow's knock): gentler, a rope stays as it is
@export var works_crash := 0.12             ## for every metre a second over that
@export var varies := 0.3                   ## one rope works this much faster than the mean, another slower
@export var tightens_from := 0.2            ## looser than this, using it pulls it tight; else it undoes it
@export_group("Slack")
@export var slack := Vector2(0.1, 0.14)     ## metres the load shifts when its ropes have all but gone: to the sides, along
@export var slack_grips := 1.3              ## metres per second per second: gentler than this it stays where it is
@export var leans := 8.0                    ## degrees it leans over at the end of that
@export var knocks_from := 0.12             ## metres a second at the end of the slack that is heard
@export var knocks_most := 0.9              ## and as loud as it gets
@export var knocks_every := 0.3             ## seconds
@export_group("Look")
@export var sags := 0.55                    ## metres the run to an anchor hangs through when it is about to go
@export var bows := 0.34                    ## and how far it swings out
@export var eases := 6.0                    ## a second: how fast what is seen follows
@export var grip_thick := 0.16              ## metres: what of a run can be looked at
