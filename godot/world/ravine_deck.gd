class_name RavineDeck
extends Node3D
## A plain deck over the ravine, a little wider than the trailer, until the real bridge stands there. It goes from the end of one road to
## the beginning of the other: take it out (it is in the group RavineDeck.GROUP) and use road.slot(&"ravine").

const GROUP := &"ravine_decks"
const PIECE: PackedScene = preload("res://kit/desert/ravine_deck.tscn")
const PIECE_LONG := 10.0
const THICK := 0.3


func _init(road: Road) -> void:
	name = "RavineDeck"
	add_to_group(GROUP)
	var slot := road.slot(&"ravine")
	var from := road.at(floorf(slot.from / Road.STEP) * Road.STEP).origin
	var to := road.at(ceilf(slot.to / Road.STEP) * Road.STEP).origin
	var length := from.distance_to(to) + 0.6
	var count := ceili(length / PIECE_LONG)
	for i in count:
		var piece := PIECE.instantiate() as Node3D
		piece.scale.z = length / count / PIECE_LONG
		piece.position = Vector3(0.0, 0.0, ((i + 0.5) / count - 0.5) * length)
		add_child(piece)
	transform = Transform3D(Basis.looking_at(to - from), (from + to) * 0.5 + Vector3.DOWN * (THICK - 0.05))
