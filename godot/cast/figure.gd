class_name Figure
extends Node3D
## The body of any of the six guys. Whoever drives it says plain things: where he is, how fast he goes, where he looks,
## what his hands do. How he moves is worked out here, in code, from those: no clips.
##
##   var figure := Figure.create(Content.find(&"guy", &"gary") as GuyDef)
##   add_child(figure)
##   figure.pose(at, yaw, velocity, delta)      every picture; everything else only when it changes
##
## at, yaw and velocity are seen from what he stands on, so on a moving truck he is as steady as on the ground:
## stand_on() says where that is drawn, and where its solid copy is for a body that falls on it.

enum Hand { LEFT, RIGHT }

const OWN_BODY := 1 << 1            ## the render layer that his own eyes don't see (project.godot: own_body)

static var TUNING: FigureTuning = preload("res://cast/figure_tuning.tres")

var guy: GuyDef
# --- Set these when they change ---
var on_floor := true
var crouching := false
var look_pitch := 0.0               ## up is plus. Where he looks sideways is pose()'s yaw
var loudness := 0.0                 ## of his voice, 0 to 1
var wind := 0.0                     ## metres a second of air going past him, besides his own speed

var bones: FigureBones
var gait: FigureGait
var arms: FigureArms
var face: FigureFace
var flop: FigureFlop

var _frame := Transform3D.IDENTITY  ## what he stands on, as drawn
var _solid := Transform3D.IDENTITY  ## and where physics has it
var _head_parts: Array[GeometryInstance3D] = []
var _lap: GeometryInstance3D        ## his trunk as he sees it himself


static func create(who: GuyDef) -> Figure:
	var made := (load("res://cast/figure.tscn") as PackedScene).instantiate() as Figure
	made.become(who)
	return made


## Shows him as this guy.
func become(who: GuyDef) -> void:
	if bones != null:
		get_up()
		for old: Node in get_children():
			old.free()
	guy = who
	var model := who.model.instantiate() as Node3D
	add_child(model)
	_head_parts.clear()
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var shown := part as MeshInstance3D
		shown.extra_cull_margin = 0.8       # (arms and legs go further than at rest)
		if String(part.name).begins_with("Head"):
			_head_parts.append(shown)
		elif String(part.name).begins_with("Lap"):
			_lap = shown
			_lap.visible = false
			_lap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bones = FigureBones.new(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	gait = FigureGait.new(self)
	arms = FigureArms.new(self)
	face = FigureFace.new(self)
	flop = null


# --- Every picture ------------------------------------------------------------------------------------------------------------

## at: his feet, upright on what he stands on. yaw: where he looks (-Z is 0). velocity: how fast he goes. All three are seen
## from what he stands on.
func pose(at: Vector3, yaw: float, velocity: Vector3, delta: float) -> void:
	delta = minf(delta, 0.05)
	gait.step(yaw, velocity, delta)
	if flop != null:
		gait.squash = 0.0
	global_transform = _frame * Transform3D(Basis(Vector3.UP, gait.facing), at)
	bones.skeleton.scale = Vector3(1.0 - gait.squash * 0.5, 1.0 + gait.squash, 1.0 - gait.squash * 0.5)
	if not is_limp():
		arms.step(delta)
	if flop != null and flop.step(at, delta):
		flop = null
	face.step(delta)
	bones.write()


# --- What he stands on ------------------------------------------------------------------------------------------------------------

## frame: how it is drawn (the truck's shown_transform()), every picture while he rides. floor_at: where physics has it (Deck.ORIGIN).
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

## height: of the cushion over his feet's place, as given to pose().
func sit(height: float) -> void:
	gait.seat = height


func stand() -> void:
	gait.seat = -1.0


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
	arms.carry(width, height)


## One hand held out in front of him, to give or show what is in it.
func hold_out(side: Hand, height := -1.0) -> void:
	arms.hold_out(side, height)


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
## eyes_at: how high the camera is over his feet, when that isn't his own eye height: his body moves up or down to fit.
func set_own(on: bool, eyes_at := -1.0) -> void:
	gait.is_own = on
	var up := eyes_at - guy.eye_height if eyes_at > 0.0 else 0.0
	bones.skeleton.position = Vector3(0.0, up, guy.girth.z + 0.05) if on else Vector3.ZERO     # (he looks out of the front of his face, down along his belly)
	_lap.visible = on
	for part: GeometryInstance3D in _head_parts:
		part.layers = OWN_BODY if on else 1


## Where his eyes are drawn, also while he tumbles.
func eyes() -> Transform3D:
	var up := Vector3.UP * (guy.eye_height - bones.rest[FigureBones.HEAD].y)
	return bones.skeleton.global_transform * bones.pose_of(FigureBones.HEAD) * Transform3D(Basis.IDENTITY, up)


func _exit_tree() -> void:
	if flop != null:
		flop.free_bodies()
		flop = null
