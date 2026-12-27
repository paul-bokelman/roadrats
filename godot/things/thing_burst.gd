class_name ThingBurst
extends CPUParticles3D
## What flies off something that is hit hard: splinters, dust, drops. Gone after a second.

const SCENE := preload("res://things/thing_burst.tscn")
const COLOURS: Dictionary[ThingDef.Stuff, Color] = {
	ThingDef.Stuff.WOOD: Color(0.72, 0.51, 0.34),
	ThingDef.Stuff.METAL: Color(0.88, 0.68, 0.50),       # (the dust it lands in)
	ThingDef.Stuff.GLASS: Color(0.62, 0.32, 0.12),
	ThingDef.Stuff.CLOTH: Color(0.93, 0.79, 0.62),
	ThingDef.Stuff.MEAT: Color(0.80, 0.24, 0.26),
	ThingDef.Stuff.LIQUID: Color(0.42, 0.70, 0.86),
	ThingDef.Stuff.RUBBER: Color(0.88, 0.68, 0.50),
	ThingDef.Stuff.STRAW: Color(0.90, 0.74, 0.38),
	ThingDef.Stuff.PLASTIC: Color(0.88, 0.68, 0.50),
	ThingDef.Stuff.PAPER: Color(0.60, 0.74, 0.52),
	ThingDef.Stuff.STONE: Color(0.80, 0.49, 0.36),
	ThingDef.Stuff.EGG: Color(0.98, 0.74, 0.22),
}
const PIECES := {ThingDef.Stuff.STRAW: Vector3(0.09, 0.008, 0.008), ThingDef.Stuff.WOOD: Vector3(0.07, 0.012, 0.016), ThingDef.Stuff.PAPER: Vector3(0.15, 0.003, 0.065)}
const NOTES_EVERY := 50              ## milliseconds

static var _last_note := 0


## strength: 0 to 1.
static func at(from: Node, place: Vector3, stuff: ThingDef.Stuff, strength: float) -> void:
	_make(from, place, stuff, roundi(lerpf(4.0, 22.0, strength)), lerpf(1.0, 3.2, strength), 9.0, Vector3.ZERO)


## Money in the wind.
static func notes(from: Thing, place: Vector3) -> void:
	if Time.get_ticks_msec() - _last_note < NOTES_EVERY:
		return
	_last_note = Time.get_ticks_msec()
	_make(from, place, ThingDef.Stuff.PAPER, 3, 1.6, 1.2, from.true_velocity() * 0.25)


static func _make(from: Node, place: Vector3, stuff: ThingDef.Stuff, many: int, fast: float, falls: float, along: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var burst := SCENE.instantiate() as ThingBurst
	burst.amount = many
	burst.color = COLOURS[stuff]
	burst.initial_velocity_min = fast * 0.4
	burst.initial_velocity_max = fast
	burst.gravity = Vector3.DOWN * falls + along
	var size := PIECES.get(stuff, Vector3.ONE * 0.022) as Vector3
	burst.scale_amount_min = 1.0
	burst.scale_amount_max = 1.6
	var piece := burst.mesh.duplicate() as BoxMesh
	piece.size = size
	burst.mesh = piece
	burst.top_level = true
	from.get_tree().current_scene.add_child(burst)
	burst.global_position = place
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
