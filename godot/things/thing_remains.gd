class_name ThingRemains
extends Node3D
## What a broken thing leaves lying where it broke: shards, a splat. Only to look at, on every machine by itself; on a Ride it
## goes along. The scene is the def's `remains`.
##   ThingRemains.leave(thing)

const LIES := 40.0                   ## seconds
const SHRINKS := 0.6
const MOST := 16                     ## the oldest goes first
const DOWN := 2.5                    ## metres below it that there may be ground

static var _all: Array[ThingRemains] = []


## Where the thing is right now, on what is under it. Broken high up in the air it leaves nothing.
static func leave(thing: Thing) -> void:
	var body := thing.solid              # (on a Ride: on the still copy of it)
	var ray := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.15, body.global_position + Vector3.DOWN * DOWN,
			Layers.WORLD | Layers.TRUCK | Layers.DECK, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var made := ThingRemains.new()
	made.add_child(thing.def.remains.instantiate())
	var at := thing.in_frame().origin + (hit["position"] as Vector3) - body.global_position
	made.transform = Transform3D(Basis(Quaternion(Vector3.UP, hit["normal"] as Vector3)) * Basis(Vector3.UP, randf() * TAU), at)
	(thing.ride.look if thing.ride != null else thing.get_tree().current_scene).add_child(made)
	for model: GeometryInstance3D in made.find_children("*", "GeometryInstance3D", true, false):
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.visibility_range_end = Thing.SMALL_SIGHT
	_all.append(made)
	if _all.size() > MOST:
		_all[0].queue_free()
	var goes := made.create_tween()
	goes.tween_interval(LIES)
	goes.tween_property(made, ^"scale", Vector3.ONE * 0.01, SHRINKS)
	goes.tween_callback(made.queue_free)


func _exit_tree() -> void:
	_all.erase(self)
