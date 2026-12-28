class_name PlaceSounds
extends SoundPart
## What a place says in the wind, so that it is heard before it is reached: things that go on (an awning flapping, a wind
## pump turning) and things that speak now and then (a door banging, tin working, a sign on its chain). Each hangs where
## the thing stands; all of a place is silent until the ears are within `T.place_far` of it.

class Voices:
	var centre: Node3D
	var loops: Array[SoundLoop] = []
	var speakers: Array[Array] = []        ## [Node3D, id]: one of them speaks every few seconds
	var speaks_in := 1.5
	var is_near := false

var _places: Array[Voices] = []


func hang(centre: Node3D) -> Voices:
	var place := Voices.new()
	place.centre = centre
	_places.append(place)
	return place


## Something that goes on, at a spot of the place. It falls off gently: as loud as recorded up to T.place_near.
func goes_on(place: Voices, id: StringName, on: Node3D) -> void:
	var sound := Audio.loop(id, on)
	if sound != null:
		sound.near(T.place_nears.get(id, T.place_near))
		sound.pitch = randf_range(0.94, 1.06)
		place.loops.append(sound)


func speaks(place: Voices, id: StringName, on: Node3D) -> void:
	place.speakers.append([on, id])


func spot(place: Voices, at: Vector3) -> Node3D:
	var out := Node3D.new()
	out.position = at
	place.centre.add_child(out)
	return out


func look(delta: float) -> void:
	var here := ears()
	for place: Voices in _places:
		if not is_instance_valid(place.centre):
			continue
		var near := here.distance_to(place.centre.global_position) < T.place_far
		if near != place.is_near:
			place.is_near = near
			for sound: SoundLoop in place.loops:
				sound.to(T.place if near else 0.0, 2.0)
		if not near or place.speakers.is_empty():
			continue
		place.speaks_in -= delta
		if place.speaks_in < 0.0:
			place.speaks_in = any(T.place_speaks)
			var who: Array = place.speakers.pick_random()
			Audio.play(who[1] as StringName, (who[0] as Node3D).global_position, any(T.place_spoken))
