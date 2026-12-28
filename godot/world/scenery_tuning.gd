class_name SceneryTuning
extends Resource
## The numbers of what stands in the land (scenery_tuning.tres). Metres, unless it says otherwise.

@export_group("Landmarks", "marks_")
@export var marks_apart := 560.0          ## one about every so many metres of road
@export var marks_ahead := Vector2(100.0, 320.0)   ## how far ahead of the driver who first sees one it stands
@export var marks_clear := 20.0           ## from the road's centre line to its foot, at least

@export_group("Along the road's edge", "edge_")
@export var edge_apart := 5.0             ## a chance of a clump of plants every so many metres, on each side
@export var edge_chance := Vector2(0.6, 1.0)      ## inside a drift of plants: in a bare stretch, in a lush one
@export var edge_out := Vector2(5.8, 15.0)         ## from the centre line: nearest, farthest
@export var edge_solid := 7.4             ## nothing that stops a truck nearer than this
@export var edge_behind := 0.35           ## the chance of a second clump behind it, out to 42 m
@export var edge_strewn := 2                ## single plants strewn out to 34 m at every such place, on each side
@export var edge_flora := 620.0           ## what grows changes every so many metres

@export_group("The open middle", "middle_")
@export var middle_apart := 60.0          ## a chance of something to look at every so many metres, on each side
@export var middle_chance := 0.24
@export var middle_from := 44.0           ## no nearer to the road

@export_group("Valley sides", "side_")
@export var side_apart := 12.0            ## fallen rock at the foot of a wall: a chance every so many metres
@export var side_chance := 0.55
@export var side_buttes := 0.3            ## a small butte before the wall, where the valley is wide: a chance every 80 m

@export_group("Far off", "far_")
@export var far_giants := 26              ## buttes and mesas beyond the valley's sides, at most
@export var far_out := Vector2(40.0, 620.0)        ## beyond the foot of the valley's side

@export_group("Along the way")
@export var poles_apart := 46.0
@export var poles_out := 10.5
@export var bend := 0.34                  ## radians of turn in 80 m that make a bend worth framing
@export var bend_sign := 0.62             ## and one worth a warning
@export var sign_before := 46.0           ## a warning stands this far before what it warns of
@export var mile := 500.0                 ## between two mile posts

@export_group("Loading")
@export var small_sight := 180.0          ## grass, sage and bones are drawn this far
