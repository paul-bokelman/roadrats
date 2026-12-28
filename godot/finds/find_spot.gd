class_name FindSpot
extends Marker3D
## A mark in a find where loot may lie: a thing is put down with its foot exactly here, turned as the mark is.

const SMALL := &"small"            ## what goes in one hand: a can of food, a bottle, cash
const TWO_HANDS := &"two_hands"    ## a gas can, a plank, a coil of rope, a wheel
const HEAVY := &"heavy"            ## what one drags and two lift; always on the ground
const SUITS: Array[StringName] = [SMALL, TWO_HANDS, HEAVY]

@export var suits: StringName = SMALL     ## the biggest thing that fits here
@export var high := false                 ## it takes a climb or a friend's boost to get there: the better loot
