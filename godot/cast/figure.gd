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

enum Hand { LEFT, RIGHT }

const OWN_BODY := 1 << 1            ## the render layer that his own eyes don't see (project.godot: own_body)

const MODEL := preload("res://cast/guy.glb")
const ON_HEAD: Array[StringName] = [&"Head", &"Face"]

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
var treads := 0.0                   ## metres a second: his legs run this fast when he goes slower

var bones: FigureBones
var gait: FigureGait
var arms: FigureArms
var face: FigureFace
var flop: FigureFlop

var _frame := Transform3D.IDENTITY  ## what he stands on, as drawn
var _solid := Transform3D.IDENTITY  ## and where physics has it
var _parts: Dictionary[StringName, GeometryInstance3D] = {}      ## his meshes: Head, Body, Face, Lap (his trunk as he sees it himself), and all he can wear
var _own := false
var _seated_at := -1.0


static func create(wears: Outfit) -> Figure:
	var made := (load("res://cast/figure.tscn") as PackedScene).instantiate() as Figure
	made._build()
	made.wear(wears)
	return made


## Changes his colour and clothes, at any time.
func wear(what: Outfit) -> void:
	outfit = what
	var on: Array[StringName] = [&"Head", &"Body", &"Face"]
	var hidden := ON_HEAD.duplicate()
	for place: WearDef.Place in WearDef.Place.values():
		var def := outfit.worn(place)
		var fitted := StringName("%s_on_%s" % [def.mesh, String(outfit.worn(WearDef.Place.TOP).mesh).trim_prefix("Top_")])
		on.append(fitted if _parts.has(fitted) else def.mesh)      # (what lies over a top may have a mesh for each)
		if def.on_head:
			hidden.append(def.mesh)
	if outfit.worn(WearDef.Place.TOP).mesh == &"Top_undershirt":
		on.append(&"Bare")                  # (his upper arms, which the other tops have sleeves over)
	if _own:
		on.append(&"Lap")
	for part: StringName in _parts:
		_parts[part].visible = on.has(part)
		_parts[part].layers = OWN_BODY if _own and hidden.has(part) else 1
	for skin: StringName in [&"Head", &"Body", &"Bare", &"Lap"]:
		_parts[skin].set_instance_shader_parameter(&"tint", outfit.worn(WearDef.Place.COLOUR).colour)


func _build() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var shown := part as MeshInstance3D
		shown.extra_cull_margin = 0.8       # (arms and legs go further than at rest)
		_parts[StringName(part.name)] = shown
	_parts[&"Lap"].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bones = FigureBones.new(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	gait = FigureGait.new(self)
	arms = FigureArms.new(self)
	face = FigureFace.new(self)


# --- Every picture ------------------------------------------------------------------------------------------------------------

## at: his feet, upright on what he stands on. yaw: where he looks (-Z is 0). velocity: how fast he goes. All three are seen
## from what he stands on.
func pose(at: Vector3, yaw: float, velocity: Vector3, delta: float) -> void:
	delta = minf(delta, 0.05)
	gait.step(at / size, yaw, velocity / size, delta)
	if flop != null:
		gait.squash = 0.0
	global_transform = _frame * Transform3D(Basis(Vector3.UP, gait.facing) * size, at)
	bones.skeleton.scale = Vector3(1.0 - gait.squash * 0.5, 1.0 + gait.squash, 1.0 - gait.squash * 0.5)
	if not is_limp():
		arms.step(delta)
	if flop != null and flop.step(at, delta):
		flop = null
	face.step(delta)
	bones.write()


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


## He goes limp and flies off like this, seen from what he stands on. pose() goes on: he stays near the place it says.
func fall(velocity: Vector3) -> void:
	if flop == null or flop.is_rising():
		if flop != null:
			flop.free_bodies()
		flop = FigureFlop.new(self, velocity)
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
func reach(side: Hand, palm: Transform3D) -> void:
	arms.reach(side, palm)


## The arm drops again. Without a side: both.
func let_go(side := -1) -> void:
	arms.let_go(side)


## 0: open, 1: a fist.
func close_hand(side: Hand, amount: float) -> void:
	arms.close(side, amount)


## Where his palm is drawn: what he holds goes here.
func palm(side: Hand) -> Transform3D:
	return bones.skeleton.global_transform * arms.palm(side)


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
