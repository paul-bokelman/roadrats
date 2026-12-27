extends Node
## Somebody hangs from the rope bridge's hand rope: tools/film.sh /abs/out.mp4 res://hands/film/rope_film.tscn --seconds=6
## At 2 s the planks under him go. --eyes=me: as he sees it, else as a friend on the bridge does.

const ROW := 62

var stage: EventsStage
var _camera := Camera3D.new()
var _mine := "--eyes=me" in OS.get_cmdline_user_args()
var _at := Vector3.ZERO


func _ready() -> void:
	stage = EventsStage.make(&"ravine", 60.0, true)
	add_child(stage)
	stage.truck.handbrake_on = true
	var me := stage.me
	var bridge := stage.events.bridge.global_transform
	var z := BridgePlan.row_z(ROW)
	var floor_ := BridgePlan.height(z) + BridgePlan.THICK
	stage.desert.prepare(bridge.origin)
	me.put_at(Transform3D(Basis.IDENTITY, bridge * Vector3(1.2, floor_ + 0.06, z)))
	_at = bridge * Vector3(BridgeDeck.ROPE_X, floor_ + 0.75, z)
	if not _mine:
		(me.look as PlayerFigure).figure.set_own(false)
		Hands.of(me).motion.from_outside = true
		add_child(_camera)
		_camera.fov = 60.0
		_camera.look_at_from_position(bridge * Vector3(-0.9, floor_ + 1.3, z - 2.3), bridge * Vector3(1.4, floor_, z))
		_camera.make_current()
	await get_tree().create_timer(0.8).timeout
	var way := (_at - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z)
	me.pitch = asin(way.y)
	await get_tree().create_timer(0.3).timeout
	me.local.input.script_intent.reach_held = true
	await get_tree().create_timer(0.9).timeout
	stage.events.bridge.give(range(ROW - 5, ROW + 6))
	await get_tree().create_timer(1.0).timeout
	me.pitch = 0.35                          # (up, to his hand)
	await get_tree().create_timer(2.0).timeout
	me.local.input.script_intent.reach_held = false
