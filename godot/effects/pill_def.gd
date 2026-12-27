class_name PillDef
extends Def
## What one pill does: effects/defs/<id>.tres. The rules pick one by its id (RunTuning.pills).

@export var words: String           ## what he reads when it starts to work. It gives nothing away that he can find out himself
@export var effect: GDScript        ## the Effect


func make() -> Effect:
	return effect.new() as Effect
