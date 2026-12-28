class_name Figure
extends Node3D
## The body of the guy, whoever plays him. Whoever drives it says plain things: where he is, how fast he goes, where he looks,
## what his hands do. How he moves is worked out here, in code, from those: no clips.
##
##   var figure := Figure.create(Outfit.for_slot(0))
##   add_child(figure)
##   figure.pose(at, yaw, velocity, delta)      every picture; everything else only when it changes
##
## at, yaw and velocity are seen from what he stands on, so on a moving truck he is as steady as on the ground:
## stand_on() says where that is drawn, and where its solid copy is for a body that falls on it.

signal breath(amount: float)        ## he breathes in, this hard (his `tired`); at ease, never

enum Hand { LEFT, RIGHT }

const OWN_BODY := 1 << 1            ## the render layer that his own eyes don't see (project.godot: own_body)

const PINCHES := Vector3(-0.04, -0.03, -0.046)      ## from the palm: between his thumb and finger, in the right hand
const MODEL := preload("res://cast/guy.glb")
const KEEPERS := "res://cast/keepers.glb"           ## what only the people at the stops wear, loaded with the first of them
const ON_HEAD: Array[StringName] = [&"Head", &"Face"]
const TIRES_AT: Array[float] = [0.3, 0.6, 0.9]

static var TUNING: FigureTuning = preload("res://cast/figure_tuning.tres")

var outfit: Outfit
# --- Set these when they change ---
var on_floor := true
var crouching := false
var look_pitch := 0.0               ## up is plus. Where he looks sideways is pose()'s yaw
var loudness := 0.0                 ## of his voice, 0 to 1
var wind := 0.0                     ## metres a second of air going past him, besides his own speed
var size := 1.0                     ## 0.5: half as big, all of him
var lean := Vector2.ZERO            ## radians he leans to his right and forward, from his ankles and hips: his feet stay
var treads := 0.0                   ## metres a second: his legs run this fast when he goes slower; sitting, his feet drum
var held := false                   ## limp, and a friend has hold of him
var held_from := Vector3.ZERO       ## that friend's eyes, seen from what he is on: he doesn't hang into them
var floating := false               ## he hangs in the air, legs dangling, arms flailing
var drinks := 0.0                   ## 0 to 1: his head goes back and his mouth opens, for a bottle or a pill
var twist := 0.0                    ## radians his trunk is turned to his left, as in a swing
var ducks := 0.0                    ## metres his head is further ahead as he sits: there is a wall behind it. His own eyes stay where they are
## 0 to 1: he pants, hunched, his head hangs, his arms and hands shake; and from 0.3, 0.6 and 0.9 he looks it: redder, his
## shirt wet, sweat on him (the model's .._1 to .._3, changed only as he passes one of the three).
var tired := 0.0:
	set(to):
		tired = to
		var stage := int(to >= TIRES_AT[0]) + int(to >= TIRES_AT[1]) + int(to >= TIRES_AT[2])
		var kept := int(to >= TIRES_AT[0] - 0.04) + int(to >= TIRES_AT[1] - 0.04) + int(to >= TIRES_AT[2] - 0.04)
		if _stage < stage or _stage > kept:   # (a little less tired than it took, he still looks it)
			_stage = clampi(_stage, stage, kept)
			if outfit != null:
				wear(outfit)
var holds_on := false               ## his hand is on a rail where he stands: he stands wide and low, ready for what comes
var pushed := Vector3.ZERO          ## what he stands on pushes him about like this (Ride.felt): he braces himself against it

var bones: FigureBones
var gait: FigureGait
var arms: FigureArms
var face: FigureFace
var lounging: FigureLounge
var flop: FigureFlop
var veil: FigureVeil

var _frame := Transform3D.IDENTITY  ## what he stands on, as drawn
var _solid := Transform3D.IDENTITY  ## and where physics has it
var _parts: Dictionary[StringName, GeometryInstance3D] = {}      ## his meshes: Head, Body, Face, Lap (his trunk as he sees it himself), and what is finer for his own eyes: .._near, and all he can wear
var _own := false
var _hidden: Array[StringName] = []         ## what his own eyes never see
var _seated_at := -1.0
var _stage := 0                     ## 0 to 3: how tired he looks


static func create(wears: Outfit) -> Figure:
	var made := (load("res://cast/figure.tscn") as PackedScene).instantiate() as Figure
	made._build()
	made.wear(wears)
	return made


## Changes his colour and clothes, at any time.
func wear(what: Outfit) -> void:
	veil.drop(_parts)
	outfit = what
	var on: Array[StringName] = [_staged(&"Head"), &"Body_near" if _own else &"Body", _staged(&"Face")]
	var hidden: Array[StringName] = [on[0], on[2]]
	for drops in _stage:                                             # (the sweat on his arms adds up; his own eyes see it)
		on.append(StringName("Sweat_%d" % (drops + 1)))
	for place: WearDef.Place in WearDef.Place.values():
		var def := outfit.worn(place)
		if def.keepers and def.mesh != &"" and not _parts.has(def.mesh):
			_add_parts(load(KEEPERS) as PackedScene)
		var fitted := StringName("%s_on_%s" % [def.mesh, String(outfit.worn(WearDef.Place.TOP).mesh).trim_prefix("Top_")])
		var shown := fitted if _parts.has(fitted) else def.mesh     # (what lies over a top may have a mesh for each)
		on.append(StringName(shown + "_near") if _own and _parts.has(StringName(shown + "_near")) else _staged(shown))
		if def.on_head:
			hidden.append(def.mesh)
	if outfit.worn(WearDef.Place.TOP).mesh == &"Top_undershirt":
		on.append(&"Bare_near" if _own else &"Bare")                  # (his upper arms, which the other tops have sleeves over)
	if _own:
		on.append(&"Lap")
	for part: StringName in _parts:
		_parts[part].visible = on.has(part)
	_hidden = hidden
	_hide_from_himself()
	for skin: StringName in [&"Head", &"Head_1", &"Head_2", &"Head_3", &"Body", &"Bare", &"Lap", &"Body_near", &"Bare_near"]:
		_parts[skin].set_instance_shader_parameter(&"tint", outfit.worn(WearDef.Place.COLOUR).colour)


## Tumbling, his own eyes see nothing of him: they lie in the middle of it, where he is open. The others do, and his shadow stays.
## That mesh as tired as he is, when the model has one.
func _staged(part: StringName) -> StringName:
	var tired_one := StringName("%s_%d" % [part, _stage])
	return tired_one if _stage > 0 and _parts.has(tired_one) else part


## Whether that mesh of his is drawn now.
func shows(part: StringName) -> bool:
	return _parts.has(part) and _parts[part].visible


func _hide_from_himself() -> void:
	for part: StringName in _parts:
		_parts[part].layers = OWN_BODY if _own and (flop != null or _hidden.has(part)) else 1


func _build() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		_add_part(part as MeshInstance3D)
	_parts[&"Lap"].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bones = FigureBones.new(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	gait = FigureGait.new(self)
	arms = FigureArms.new(self)
	face = FigureFace.new(self)
	lounging = FigureLounge.new(self)
	veil = FigureVeil.new(self)


func _add_part(part: MeshInstance3D) -> void:
	part.extra_cull_margin = 0.8            # (arms and legs go further than at rest)
	_parts[StringName(part.name)] = part


## Clothes from another file, made for the same bones.
func _add_parts(from: PackedScene) -> void:
	var file := from.instantiate()
	for part: Node in file.find_children("*", "MeshInstance3D", true, false):
		part.owner = null
		part.reparent(bones.skeleton, false)
		(part as MeshInstance3D).skeleton = NodePath("..")
		_add_part(part as MeshInstance3D)
	file.free()


# --- Every picture ------------------------------------------------------------------------------------------------------------

## at: his feet, upright on what he stands on. yaw: where he looks (-Z is 0). velocity: how fast he goes. All three are seen
## from what he stands on.
func pose(at: Vector3, yaw: float, velocity: Vector3, delta: float) -> void:
	delta = minf(delta, 0.05)
	lounging.step(delta)
	gait.step(at / size, yaw, velocity / size, delta)
	if flop != null:
		gait.squash = 0.0
	global_transform = _frame * Transform3D(Basis(Vector3.UP, gait.facing) * size, at)
	bones.skeleton.scale = Vector3(1.0 - gait.squash * 0.5, 1.0 + gait.squash, 1.0 - gait.squash * 0.5)
	if not is_limp():
		lounging.place_hands()
		arms.step(delta)
	if flop != null and flop.step(at, delta):
		flop = null
		_hide_from_himself()
	face.step(delta)
	bones.write()
	if not _own:
		veil.step(_parts, delta)


# --- What he stands on ------------------------------------------------------------------------------------------------------------

## frame: how it is drawn (the Ride's shown_transform()), every picture while he rides. floor_at: where physics has it (Deck.origin_of(ride)).
## Without arguments: the world.
func stand_on(frame := Transform3D.IDENTITY, floor_at := Transform3D.IDENTITY) -> void:
	if floor_at != _solid and flop != null:
		flop.change_floor(frame.affine_inverse() * _frame, _solid, floor_at)
	_frame = frame
	_solid = floor_at


func solid() -> Transform3D:
	return _solid


func shown() -> Transform3D:
	return _frame


# --- What he does ---------------------------------------------------------------------------------------------------------------------

## height: of the cushion over his feet's place, as given to pose(). eyes_at: how high the camera is over that place, when it
## isn't where his own eyes are: in his own view his body moves up or down to fit.
func sit(height: float, eyes_at := -1.0) -> void:
	if gait.seat != height / size or _seated_at != eyes_at / size:
		gait.seat = height / size
		_seated_at = eyes_at / size
		_fit_to_eyes()


func stand() -> void:
	if gait.seat >= 0.0:
		gait.seat = -1.0
		arms.leave_wheel()
		_fit_to_eyes()


## Sitting: his hands hold this steering wheel, in the world as drawn, every picture. Its Z is the column, its Y the top when it
## is straight. They turn with it as far as arms go. A hand that is told something else does that.
func drive(wheel: Transform3D, radius: float) -> void:
	arms.drive(wheel, radius)


## Sitting beside whoever drives: the hand on that side holds the wheel too, and he leans over to it. Every picture.
func grab_wheel(wheel: Transform3D, radius: float) -> void:
	arms.drive(wheel, radius, Hand.LEFT if (wheel.origin - global_position).dot(global_basis.x) < 0.0 else Hand.RIGHT)


func leave_wheel() -> void:
	arms.leave_wheel()


## One hiccup: all of him jumps.
func hiccup(much := 1.0) -> void:
	gait.jolt(much)
	arms.jolt(much)


## He hangs about, until lounge(FigureLounge.Pose.NONE): looks round, scratches himself and yawns now and then (not for a photo).
## seat: how high what he sits or lies on is over his feet's place; -1: he stands. ARM_ROUND: the friend's side.
## LEANS: he stands on the ground at the place given to pose(), and the wall is so many metres behind that.
func lounge(how: FigureLounge.Pose, seat := -1.0, friend := Hand.RIGHT, wall := FigureLounge.WALL) -> void:
	lounging.take(how, friend, wall)
	crouching = how == FigureLounge.Pose.CROUCHES
	if seat >= 0.0:
		sit(seat)
	else:
		stand()


## His hands fly up before his face and he turns away: at a flash.
func flinch() -> void:
	lounging.flinch()


## He goes limp and flies off like this, seen from what he stands on. pose() goes on: he stays near the place it says.
func fall(velocity: Vector3) -> void:
	if flop == null or flop.is_rising():
		if flop != null:
			flop.free_bodies()
		flop = FigureFlop.new(self, velocity)
		_hide_from_himself()
	else:
		flop.throw(velocity)


func get_up() -> void:
	if flop != null and not flop.is_rising():
		flop.rise()


func is_limp() -> bool:
	return flop != null and not flop.is_rising()


# --- Hands ----------------------------------------------------------------------------------------------------------------------------------

## Both hands under something this wide, its underside this high over his feet.
func carry(width: float, height: float) -> void:
	arms.carry(width / size, height / size)


## One hand held out in front of him, to give or show what is in it.
func hold_out(side: Hand, height := -1.0) -> void:
	arms.hold_out(side, height / size)


## Puts his palm here, in the world as drawn: every picture while it lasts. -Z: where the fingers point, +Y: the back of the hand.
## hangs: with nothing under him; his arm gets as long as it takes.
func reach(side: Hand, palm: Transform3D, hangs := false) -> void:
	arms.reach(side, palm, hangs)


## His fingertips on something small, or his hand round something this wide: every picture while it lasts. `at` is in the world as drawn.
func touch(side: Hand, at: Vector3, thickness := 0.0) -> void:
	var up := global_basis.y.normalized()
	var shoulder := bones.skeleton.global_transform * bones.pose_of(FigureBones.UPPER_L + side * FigureBones.ARM).origin
	var ahead := (at - shoulder).normalized()
	var out := global_basis.x.normalized() * (1.0 if side == Hand.RIGHT else -1.0)
	if thickness > 0.0:                     # (round it from its side, thumb up)
		arms.reach(side, Transform3D(Basis.looking_at(ahead - up * ahead.dot(up), out), at + out * thickness * 0.5))
		grip(side, thickness)
	else:
		var hand := Basis.looking_at(ahead, up + out * 0.4)
		arms.reach(side, Transform3D(hand, at - hand * (PINCHES * Vector3(1.0 if side == Hand.RIGHT else -1.0, 1.0, 1.0)) * size))
		shape_hand(side, HandPoses.Pose.PINCH)


## What he has between his fingers goes to his mouth, or a bottle this wide does: every picture while it lasts. `drinks` tips his head back.
func to_mouth(side: Hand, thickness := 0.0) -> void:
	arms.to_mouth(side, thickness)


## Both hands on a broom, every picture. ready: 0 he sweeps, 1 he holds it up to strike; then swing: -1 drawn back over his right
## shoulder, 1 all the way through to his left. Where the broom is, in the world as drawn: the middle of his grip, bristles along -Y.
func hold_broom(ready: float, swing := 0.0) -> Transform3D:
	return bones.skeleton.global_transform * arms.hold_broom(ready, swing)


## His right hand wipes a counter this high over his feet, every picture.
func wipe(height: float) -> void:
	arms.wipe(height / size)


## The arm drops again. Without a side: both.
func let_go(side := -1) -> void:
	arms.let_go(side)


## The shape of his hand, until let_go(): a pose, or part of the way there from a loose hand. Where the hand is says reach().
func shape_hand(side: Hand, pose_: HandPoses.Pose, amount := 1.0) -> void:
	arms.fingers.shape(side, HandPoses.Pose.RELAXED, pose_, clampf(amount, 0.0, 1.0))


## His fingers round something this many metres across: a rail 0.04, a bottle 0.07, a jar 0.13. His palm lies on its skin.
func grip(side: Hand, thickness: float) -> void:
	arms.fingers.close_round(side, thickness / size)


## 0: open, 0.35: loose, 0.7: round a rail, 1: a fist.
func close_hand(side: Hand, amount: float) -> void:
	arms.fingers.shut(side, amount)


## Where his palm is drawn: what he holds goes here.
func palm(side: Hand) -> Transform3D:
	return bones.skeleton.global_transform * arms.palm(side)


## Where his ankle is drawn, for a friend's hand (grip it 0.13 wide).
func ankle(side: Hand) -> Vector3:
	var shin := bones.pose_of(FigureBones.SHIN_L + side * FigureBones.LEG)
	return bones.skeleton.global_transform * (shin * (bones.shift[FigureBones.FOOT_L + side * FigureBones.LEG] * 0.75))


# --- For his own eyes -----------------------------------------------------------------------------------------------------------------------------

## Whether this machine's player looks out of him: then his head and the skin of his trunk are only seen by the others. His shadow stays whole.
func set_own(on: bool) -> void:
	_own = on
	gait.is_own = on
	_fit_to_eyes()
	wear(outfit)


func _fit_to_eyes() -> void:
	if not _own:
		bones.skeleton.position = Vector3.ZERO
		return
	var up := 0.0
	if gait.seat >= 0.0 and _seated_at > 0.0:
		up = _seated_at - (gait.hips_on_seat() + TUNING.eye_height - bones.rest[FigureBones.PELVIS].y)
	bones.skeleton.position = Vector3(0.0, up, TUNING.girth.z + 0.05)      # (he looks out of the front of his face, down along his belly)


## Where his eyes are drawn, also while he tumbles.
func eyes() -> Transform3D:
	var up := Vector3.UP * (TUNING.eye_height - bones.rest[FigureBones.HEAD].y)
	return bones.skeleton.global_transform * bones.pose_of(FigureBones.HEAD) * Transform3D(Basis.IDENTITY, up)


func _exit_tree() -> void:
	if flop != null:
		flop.free_bodies()
		flop = null
