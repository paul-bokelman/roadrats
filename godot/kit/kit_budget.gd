class_name KitBudget
extends Resource
## What a piece may cost. The kit's tests hold every piece to it: kit_budget.tres.

@export var triangles: Dictionary[StringName, int] = {}         ## most triangles in one piece, by group
@export var materials := 4                                      ## most materials in one model
@export var solids := 12                                        ## most collision shapes in one piece
@export var small := 0.8                                        ## metres: anything smaller all round casts no shadow
@export var overhang := 0.12                                    ## metres a collision shape may stick out of its model
