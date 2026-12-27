class_name WorldTuning
extends Resource
## The numbers of the road and its land (world_tuning.tres). Metres, unless it says otherwise. Slopes: metres up per metre along.

@export_group("Stretches", "length_")
@export var length_flats := 1300.0
@export var length_canyon := 1200.0
@export var length_hills := 1350.0
@export var length_ravine := 420.0
@export var length_slot := 200.0          ## of the quiet road past a stop

@export_group("Bends", "bend_")
@export var bend_flats := 260.0           ## tightest radius
@export var bend_canyon := 82.0
@export var bend_hills := 150.0
@export var bend_quiet := 420.0           ## past a stop, over the ravine, through an event
@export var bend_hairpin := 18.0
@export var bend_ledge := 130.0

@export_group("Slopes")
@export var steepest := 0.17              ## anywhere
@export var tightest_crest := 72.0        ## radius of a hilltop: at 25 m/s a truck goes light but stays down
@export var climb_leg := 150.0            ## length of a leg between two hairpins
@export var climb_slope := 0.095
@export var hairpin_slope := 0.045
@export var ledge_slope := 0.04
@export var hill_height := 6.5            ## half of a big hill
@export var wash_depth := 3.4             ## of a sudden dip

@export_group("Room")
@export var reach := 3900.0               ## the road keeps this near the origin
@export var road_apart := 330.0           ## between two parts of the road that don't follow on each other
@export var pad := Vector2(48.0, 34.0)    ## a stop's flat ground: along the road, away from it
@export var pad_gap := 5.5                ## from the centre line to the pad's near edge

@export_group("Cliffs")
@export var canyon_height := 34.0
@export var canyon_width := 15.0          ## from the centre line to the foot of the wall
@export var ledge_height := 26.0          ## of the wall over the ledge road
@export var ravine_half := 15.4           ## half its width, from rim to rim
@export var ravine_gap := 16.0            ## half the gap in the road: the bridge (events/) is 32.6 long and lies 0.3 on each end
@export var ravine_deck := 3.6            ## width of what crosses it: the trailer is 2.4
@export var ravine_depth := 52.0
@export var gorge_half := 24.0            ## beside the ledge road
@export var gorge_depth := 48.0

@export_group("Land")
@export var bench_height := 13.0          ## of the cliffs in the open land, about
@export var bench_from := 34.0            ## none nearer to the road
@export var bench_rocks := 340.0          ## how far from the road their edges are dressed in rock

@export_group("Loading")
@export var solid_reach := 96.0           ## ground is solid this far round everything that is followed
@export var rocks_sight := 1500.0
@export var things_sight := 520.0
