class_name StopSpot
extends Marker3D
## A mark in a stop: where something stands and which way it looks (-Z), for whoever puts it there.

const PARKING := &"parking"       ## where the parked truck's nose stops, on the ground; it looks to -Z. See Stop.parked
const TRAILER := &"trailer"       ## where the middle of its trailer's deck is then
const KEEPER := &"keeper"         ## whoever runs the place
const CREW := &"crew"             ## the start: where the four begin
const CAMERA := &"camera"         ## the start: the menu's view. The buyer: the group photo's
const PHOTO := &"photo"           ## the buyer: where each of the four stands for the photo
const HOSE := &"hose"             ## the gas station: where the hose comes out of the pump
const JUKEBOX := &"jukebox"       ## the diner: its foot; it plays to -Z
const RADIO := &"radio"           ## the stall: a free place on the table for a pocket radio, on the table's top

@export var role: StringName
