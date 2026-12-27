class_name WearDef
extends Def
## One thing a player can choose about how he looks: a colour, a hat, a top or an extra. cast/wear/<id>.tres.

enum Place { COLOUR, HAT, TOP, EXTRA }

@export var place: Place
@export var order := 0              ## in a list to choose from; the first ones are what players start with
@export var mesh: StringName        ## its mesh in guy.glb. Empty: nothing
@export var keepers := false       ## only the people at the stops wear it: no player can choose it (its mesh is in keepers.glb)
@export var on_head := false        ## his own eyes don't see it
@export var colour := Color.WHITE   ## of his skin (Place.COLOUR only)
