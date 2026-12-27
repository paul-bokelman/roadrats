class_name ThingDef
extends Def
## What one kind of loose thing is like: things/defs/<id>.tres. All of it is data; no thing has code of its own.
## Metres, kilos, seconds. The piece (from the kit) gives the look and the solid shapes; its origin is under its middle.

enum Size { ONE_HAND, TWO_HANDS, HEAVY }                ## HEAVY: two people lift it, one only drags it
## What it is made of: how it sounds and what flies off it.
enum Stuff { WOOD, METAL, GLASS, CLOTH, MEAT, LIQUID, RUBBER, STRAW, PLASTIC, PAPER, STONE }
enum Work { NOTHING, SWING, DRINK, EAT, SWALLOW, POUR }  ## what the punch button does with it in his hands. NOTHING: it throws it
enum Food { NOBODY, PEOPLE, TIGER }

@export var piece: PackedScene
@export var size := Size.ONE_HAND
@export var stuff := Stuff.WOOD
@export var mass := 1.0
@export var friction := 0.6
@export var bounce := 0.1
@export var rolls := false                ## round: it goes on rolling
@export var worth := 0.0                  ## dollars, whole
@export var food_for := Food.NOBODY
@export var burns := false                ## (nothing sets fire to anything yet)
@export var work := Work.NOTHING

@export_group("Hitting")
@export var hits_like := 0.0              ## it hits like something of so many kilos, at least (a rock, a bottle)
@export var swings := 0.0                 ## the blow of a full swing with it (HandsTuning.hit_floors is what floors somebody)

@export_group("Breaking")
@export var breaks_at := 0.0              ## a knock that changes its speed by so much breaks it (m/s). 0: nothing does
@export var breaks_into: Array[StringName] = []   ## other things

@export_group("Inside")
@export var holds := &""                  ## what is in it: gas, water, beer, notes
@export var amount := 0.0                 ## litres, or whatever it counts
@export var pours := 0.0                  ## a second, poured or drunk
@export var spills := 0.0                 ## a second, while it lies on its side

@export_group("In the wind")
@export var drag := 0.0                   ## newtons for each (metre a second) squared of air going past
@export var blows_from := 0.0             ## out of anybody's hands, air this fast takes what is in it. 0: never
@export var blows := 0.0                  ## so much a second

@export_group("Lid")
@export var lid: PackedScene              ## its origin is its hinge (along x)
@export var hinge := Vector3.ZERO
@export var opens := -105.0               ## degrees

@export_group("In his hands")             ## only where its shape misleads (HoldGrip works out the rest)
@export var hold_hands := 0               ## 1 or 2; 0: as its shape says
@export var hold_at := Vector3.ZERO       ## where the fist goes round it
@export var hold_up := Vector3.UP         ## and which way of it is up then
@export var hold_hangs := false           ## it hangs from his hand


func is_heavy() -> bool:
	return size == Size.HEAVY


## People walk through it (and kick it) instead of stumbling over it; thrown, it still hits them.
func is_small() -> bool:
	return size == Size.ONE_HAND
