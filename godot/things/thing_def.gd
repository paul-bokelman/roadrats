class_name ThingDef
extends Def
## What one kind of loose thing is like: things/defs/<id>.tres. All of it is data; no thing has code of its own.
## Metres, kilos, seconds. The piece (from the kit) gives the look and the solid shapes; its origin is under its middle.

enum Size { ONE_HAND, TWO_HANDS, HEAVY }                ## HEAVY: two people lift it, one only drags it
## What it is made of: how it sounds and what flies off it.
enum Stuff { WOOD, METAL, GLASS, CLOTH, MEAT, LIQUID, RUBBER, STRAW, PLASTIC, PAPER, STONE, EGG }
enum Work { NOTHING, SWING, DRINK, EAT, SWALLOW, POUR, TAKE }  ## what the punch button does with it in his hands. NOTHING: it throws it
enum Food { NOBODY, PEOPLE, TIGER }

@export var piece: PackedScene            ## its shapes, and its model (things/pieces)
@export var looks: Array[PackedScene]     ## models it may have besides: which one follows from its name, and means nothing
@export var glints := false               ## tiny: loose, it has a pale rim from a few metres off, so that one finds it
@export var size := Size.ONE_HAND
@export var stuff := Stuff.WOOD
@export var mass := 1.0
@export var friction := 0.6
@export var bounce := 0.1
@export var rolls := false                ## round: it goes on rolling
@export var worth := 0.0                  ## dollars, whole: what a keeper asks for it
@export var money := 0                    ## dollars it IS: picked up, it is gone and the crew has them (Things.cash_found)
@export var food_for := Food.NOBODY
@export var burns := false                ## (nothing sets fire to anything yet)
@export var work := Work.NOTHING

@export_group("Hitting")
@export var hits_like := 0.0              ## it hits like something of so many kilos, at least (a rock, a bottle)
@export var swings := 0.0                 ## the blow of a full swing with it (HandsTuning.hit_floors is what floors somebody)

@export_group("Breaking")
@export var breaks_at := 0.0              ## a knock that changes its speed by so much breaks it (m/s). 0: nothing does
@export var breaks_into: Array[StringName] = []   ## other things
@export var remains: PackedScene          ## lies there for a while, only to look at (ThingRemains)

@export_group("Inside")
@export var holds := &""                  ## what is in it: gas, water, beer, notes
@export var amount := 0.0                 ## litres, or whatever it counts
@export var pours := 0.0                  ## a second, poured
@export var gulp := 0.0                   ## of `amount`, that one bite or gulp takes. 0: all of it in one go
@export var food := 0.0                   ## strength (0 to 1) that one bite or gulp gives back
@export var spills := 0.0                 ## a second, while it lies open on its side
@export var gives := &""                  ## this kind of thing comes out of it, one at a time: `amount` of them
@export var fills: Array[StringName] = [] ## parts of its model that show how full it is, nearly empty first (ThingParts)
@export var empty_look: PackedScene       ## its model once there is nothing left in it
@export var empty_title := ""             ## what it is called then. "": as before
@export var rattles := &""                ## it sounds like this as it is moved about with something in it
@export var fills_add := false            ## all of them up to there (eggs). Else only that one (a heap)

@export_group("In the wind")
@export var drag := 0.0                   ## newtons for each (metre a second) squared of air going past
@export var blows_from := 0.0             ## out of anybody's hands, air this fast takes what is in it. 0: never
@export var blows := 0.0                  ## so much a second

@export_group("Lid")
@export var opens := 0.0                  ## degrees the "lid" of its model turns, about its own x. 0: it has none that turns

@export_group("Ground")
@export var lays := false                 ## lying still in the world it is solid ground for wheels and feet (ThingGround); put down, it is laid ahead of him
@export var snaps_over := 0.0             ## metres a second: over a gap, a wheel that crosses it faster breaks it. 0: never

@export_group("In his hands")             ## only where its shape misleads (HoldGrip works out the rest)
@export var hold_hands := 0               ## 1 or 2; 0: as its shape says
@export var hold_at := Vector3.ZERO       ## where the fist goes round it
@export var hold_up := Vector3.UP         ## and which way of it is up then
@export var hold_hangs := false           ## it hangs from his hand
@export var hold_on_palm := false         ## however thin it is: his fist would hide what is written on it


## As Audio knows it: "wood".
func made_of() -> StringName:
	return name_of(stuff)


static func name_of(what: Stuff) -> StringName:
	return StringName((Stuff.find_key(what) as String).to_lower())


func is_heavy() -> bool:
	return size == Size.HEAVY


## People walk through it (and kick it) instead of stumbling over it; thrown, it still hits them.
func is_small() -> bool:
	return size == Size.ONE_HAND
