class_name Ladder
extends Node3D
## Something to climb. Its origin is its foot, on the ground, between the rails; whoever climbs hangs on its +z side.
## It only says where it is: the player does the climbing , the kit draws it, rungs RUNG apart.
## What is at the top decides whether he can go on: with room there he pulls himself up, otherwise he looks over the edge.

const GROUP := &"ladders"
const RUNG := 0.3
const BESIDE := 0.15                ## metres next to the rails that still count
const BEFORE := 0.8                 ## and in front of them

@export var height := 3.0           ## of the edge it leans on
@export var width := 0.5
@export var peek := 0.2             ## his eyes get this far above the edge


func _enter_tree() -> void:
	add_to_group(GROUP)


## The one somebody with his feet there could hold on to, or null.
static func near(node: Node, feet: Vector3) -> Ladder:
	for found: Node in node.get_tree().get_nodes_in_group(GROUP):
		var ladder := found as Ladder
		var at := ladder.to_local(feet)
		if absf(at.x) < ladder.width * 0.5 + BESIDE and at.z > -0.1 and at.z < BEFORE and at.y > -RUNG and at.y < ladder.height - RUNG:
			return ladder
	return null


## Away from the wall.
func front() -> Vector3:
	return global_basis.z


## Which way somebody climbing it looks.
func yaw() -> float:
	return global_rotation.y


## Where he hangs: his feet this high, and so far before the rungs.
func hang(up: float, before: float) -> Vector3:
	return to_global(Vector3(0.0, up, before))


## The rung (or the edge) nearest to this height for one hand: the left has the even ones, the right the odd ones.
func grip(up: float, side: float) -> Vector3:
	var odd := 0.0 if side < 0.0 else 1.0
	var rung := maxf((roundf((up / RUNG - odd) * 0.5) * 2.0 + odd) * RUNG, RUNG)
	return to_global(Vector3(side * width * 0.32, minf(rung, height), 0.03))
