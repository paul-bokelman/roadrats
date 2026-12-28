class_name FindDef
extends Def
## A small place beside the road: finds/defs/<id>.tres. Its model and scene come from tools/kit/finds*.py.

@export var kind: StringName       ## &"wreck", &"shack" or &"camp": what the road's place asks for (Find.KINDS)
@export var scene: PackedScene     ## its root is a Find
@export var sign: PackedScene      ## the board that stands where its track leaves the road: a kit piece, its arrow to +X
