class_name Layers
## The physics layers, in one place. Use these names; never a bare number.
## The names in project.godot ([layer_names]) say the same.

const WORLD := 1 << 0        ## ground, rock, buildings: what stands still
const PEOPLE := 1 << 1       ## the players' bodies
const THINGS := 1 << 2       ## loose things that are carried, thrown and slide about
const TRUCK := 1 << 3        ## the truck's body and wheels in the world
const DECK := 1 << 4         ## the still copy of the truck that its riders and its load stand on
const ANIMALS := 1 << 5      ## the tiger, the cattle
const PEOPLE_ONLY := 1 << 6  ## stops people and lets things through (the air over a fence)
