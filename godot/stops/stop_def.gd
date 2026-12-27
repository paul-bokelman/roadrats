class_name StopDef
extends Def
## A place along the road: stops/defs/<id>.tres.

@export var kind: StringName       ## what the rules call it: RunRoute, RunTuning.sells
@export var scene: PackedScene     ## its root is a Stop
