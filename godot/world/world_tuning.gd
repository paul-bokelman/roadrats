class_name WorldTuning
extends Resource
## The numbers of the road and its land (world_tuning.tres). Metres, unless it says otherwise. Slopes: metres up per metre along.

@export_group("Stretches", "length_")
@export var length_road := 4500.0         ## the whole road, about
@export var length_flats := 470.0
@export var length_canyon := 560.0
@export var length_hills := 560.0
@export var length_ravine := 300.0
@export var length_slot := 160.0          ## of the quiet road past a stop
@export var stops := 3                    ## between the start and the buyer

@export_group("Bends", "bend_")
@export var bend_flats := 110.0           ## tightest radius
@export var bend_canyon := 58.0
@export var bend_hills := 80.0
@export var bend_quiet := 300.0           ## over the ravine, through an event
@export var bend_stop := 420.0            ## past a stop: its flat ground lies 5.5 m from the centre line all along
@export var bend_hairpin := 18.0
@export var bend_ledge := 110.0

@export_group("Slopes")
@export var steepest := 0.2               ## anywhere
@export var tightest_crest := 60.0        ## radius of a hilltop: at 25 m/s a truck goes light but stays down
@export var climb_leg := 96.0             ## length of a leg between two hairpins
@export var climb_slope := 0.12
@export var hairpin_slope := 0.045
@export var ledge_slope := 0.04
@export var hill_height := 5.0            ## half of a big hill
@export var wash_depth := 3.0             ## of a sudden dip
@export var pitch_slope := 0.19           ## of the steep loose pitch in the hills
@export var pitch_length := 56.0

@export_group("Room")
@export var reach := 1700.0               ## the road keeps this near the origin
@export var road_apart := 300.0           ## between two parts of the road that don't follow on each other
@export var pad := Vector2(48.0, 34.0)    ## a stop's flat ground: along the road, away from it
@export var pad_gap := 5.5                ## from the centre line to the pad's near edge
@export var find_pad := 14.0              ## a find's flat ground, each way
@export var finds := Vector2i(5, 7)       ## how many a run

@export_group("Valley", "valley_")
@export var valley_flats := Vector2(120.0, 240.0)       ## from the centre line to the foot of its side: least, most
@export var valley_hills := Vector2(70.0, 150.0)
@export var valley_slot := Vector2(80.0, 120.0)
@export var valley_climb := 46.0
@export var valley_ravine := Vector2(80.0, 130.0)
@export var valley_wall := Vector2(42.0, 78.0)          ## how high its mesa walls stand: least, most
@export var valley_drop := 75.0                         ## and how far down it goes where the side is a drop
@export var valley_cap := 18.0            ## the last step of a mesa, 30 m behind where its foot would be if it were not crooked: nobody scrambles up it
@export var valley_between := 80.0                      ## rock left standing between two parts of the road, at least

@export_group("Cliffs")
@export var canyon_height := 46.0
@export var canyon_width := 15.0          ## from the centre line to the foot of the wall
@export var ledge_height := 34.0          ## of the wall over the ledge road
@export var ledge_verge := 7.6            ## from the centre line to the edge of the drop
@export var ravine_half := 15.4           ## half its width, from rim to rim
@export var ravine_gap := 16.0            ## half the gap in the road: the bridge (events/) is 32.6 long and lies 0.3 on each end
@export var ravine_deck := 3.6            ## width of what crosses it: the trailer is 2.4
@export var ravine_depth := 52.0

@export_group("Troubles", "trouble_")
@export var trouble_apart := Vector2(250.0, 400.0)      ## from one to the next
@export var trouble_washboard := 0.075    ## half the height of its waves, at the worst
@export var trouble_ruts := 0.2           ## how deep
@export var trouble_hole := 0.15          ## and how much deeper a hole in a rut is
@export var trouble_ditch := 0.75         ## a washout's depth
@export var trouble_gap := Vector2(1.2, 2.5)            ## and its width
@export var trouble_dune := 0.4           ## how high sand lies over the road

@export_group("Grip", "grip_")
@export var grip_tar := 1.0               ## a ground's friction is a wheel's grip on it
@export var grip_dirt := 0.85
@export var grip_sand := 0.75
@export var grip_loose := 0.5

@export_group("Loading")
@export var solid_reach := 96.0           ## ground is solid this far round everything that is followed
@export var rocks_sight := 1500.0
@export var things_sight := 520.0

## Kept for the scenery, which still asks for them: there are no benches in the valley.
@export_group("Land")
@export var bench_height := 13.0
@export var bench_from := 34.0
@export var bench_rocks := 340.0
@export var gorge_half := 24.0
@export var gorge_depth := 48.0
