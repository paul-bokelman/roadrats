class_name Carryable
extends Node
## Something a player can pick up, carry and throw. Its parent is the physics body that gets carried.
## Carrying itself (hands, weight, throwing) is the player's job.

## It left somebody's hands, or his fist hit it. thrown: hard (what is fragile breaks).
signal dropped(by: Node, thrown: bool)
signal taken(by: Node)              ## somebody has hold of it now (on every machine)

@export var hands_needed := 1       ## players it takes to lift (2 = a two-person thing)
@export var drag_only := false      ## never lifted: whoever takes hold drags it over the floor (hands_needed: how many can)
@export var front_away := false     ## he holds it with its front (+Z) away from him, not towards him
@export var use_prompt := ""        ## what it does while he holds it and presses "punch" (Player.using); empty: nothing
@export var knocks_out := false     ## thrown hard it floors whoever it hits, however light it is (a hammer, a bottle)
@export_group("In one's hands")     ## only where its shape misleads (whoever holds it works out the rest)
@export var hold_hands := 0         ## 1 or 2; 0: as its shape says
@export var hold_at := Vector3.ZERO ## held in one: where the fist goes round it, seen from its body
@export var hold_up := Vector3.UP   ## and which way of it is up then
@export var hold_hangs := false     ## it hangs from his hand
@export var hold_points := false    ## it points ahead, like a pistol, not up
@export_group("")
@export var enabled := true

var holders: Array[Node] = []       ## who has hold of it now
var extra_hands := 0                ## what a strong one among them lifts beyond his own share
var let_go_by: Node                 ## host: who threw, dropped or punched it last, until it lies still. It never hurts him


func body() -> RigidBody3D:
	return get_parent() as RigidBody3D


func is_lifted() -> bool:
	return not drag_only and holders.size() + extra_hands >= hands_needed


## One person's: held in front of him. Anything else is a matter of ends, sides and friends.
func is_big() -> bool:
	return drag_only or hands_needed > 1


## Kilos it feels like when it goes over the floor: what slides or rolls well feels lighter than it is.
func load_on_floor() -> float:
	var feel := body().physics_material_override
	return body().mass * lerpf(0.3, 1.0, clampf((feel.friction if feel != null else 1.0) / 0.6, 0.0, 1.0))
