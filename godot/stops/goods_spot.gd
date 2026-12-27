class_name GoodsSpot
extends Marker3D
## One thing that can be bought or taken in a stop. What is shown there is its child; selling it is somebody else's work.

const WATER := &"water"           ## for the radiator, from a barrel: free

@export var item: StringName      ## as in RunTuning.prices, or WATER


## In dollars.
func price() -> int:
	return RunTuning.standard().prices.get(item, 0)
