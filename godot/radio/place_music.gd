class_name PlaceMusic
extends Node3D
## The music of a stop: the diner's jukebox, the stall's pocket radio. It goes on whether or not anybody is there, and in some
## runs it isn't on at all.

var silent := false                      ## for this whole run
var source: MusicSource

var _clock: MusicClock
var _programme := Programme.new()
var _room := AABB()                      ## seen from the stop; nothing: no walls
var _door := Vector3.ZERO
var _doorway := 1.0
var _stop: Node3D


## Put it into the stop, where the thing is. waits: seconds of nothing between two pieces, at least and at most.
static func create(group: StringName, reach: MusicReach, waits: Vector2, clock: MusicClock, draw: int, tuning: RadioTuning) -> PlaceMusic:
	var music := PlaceMusic.new()
	music.name = "Music"
	music._clock = clock
	music._doorway = tuning.doorway
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([draw, group])
	music.silent = dice.randf() < tuning.silent_visits
	for stream: AudioStream in MusicFiles.numbered(group):
		music._programme.add(stream, dice.randf_range(waits.x, waits.y))
	music._programme.starts_at = dice.randf() * music._programme.length
	music.source = MusicSource.create(reach)
	music.add_child(music.source)
	return music


## The walls around it, and the middle of the way in; seen from the stop it is in.
func stand_in(room: AABB, door: Vector3) -> void:
	_room = room
	_door = door


func _ready() -> void:
	_stop = get_parent() as Node3D


## Somebody on this machine hears it now.
func is_playing() -> bool:
	return source.is_playing()


func _process(_delta: float) -> void:
	source.follow(null if silent else _programme.at(_clock.seconds))
	var ears := get_viewport().get_camera_3d()
	if ears != null and _room.has_volume():
		source.open = openness(_stop.global_transform.affine_inverse() * ears.global_position)


## at: seen from the stop.
func openness(at: Vector3) -> float:
	return 1.0 if _room.has_point(at) else clampf(1.0 - at.distance_to(_door) / _doorway, 0.0, 1.0)
