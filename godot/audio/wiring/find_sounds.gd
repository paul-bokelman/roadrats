class_name FindSounds
extends PlaceSounds
## The wrecks, shacks and camps beside the road, each with a voice of its own that carries to the road: by the find's id,
## what goes on there and what speaks in the wind, and where in it (seen from its middle, +Z towards its track).

const LOOPS: Dictionary[StringName, Array] = {
	&"prospector": [&"awning_flap", Vector3(-2.3, 1.5, -1.9), &"camp_fire", Vector3(0.5, 0.3, 2.3)],
	&"cowboy_camp": [&"awning_flap", Vector3(-0.6, 2.6, -2.2)],
	&"flamingo_trailer": [&"awning_flap", Vector3(-0.5, 2.2, -1.2)],
	&"school_bus": [&"awning_flap", Vector3(-0.6, 2.2, 1.6)],
	&"tail_end": [&"awning_flap", Vector3(3.6, 3.0, -2.6)],
	&"drive_in": [&"awning_flap", Vector3(0.0, 4.0, -4.0)],
	&"wind_pump": [&"windpump", Vector3(0.3, 6.6, 0.0)],
	&"throne_row": [&"awning_flap", Vector3(-5.2, 5.5, -0.6)],
	&"leaky_tank": [&"water_pour", Vector3(0.0, 3.0, -1.0)],
	&"spilled_load": [&"flies", Vector3(0.0, 0.6, 1.0)],
	&"nose_dive": [&"flies", Vector3(-1.6, 1.0, 0.5)],
}
const SPEAKS: Dictionary[StringName, Array] = {
	&"hermit": [&"tin_creak", Vector3(0.0, 4.0, -0.9), &"sign_squeak", Vector3(2.0, 4.5, -0.9)],
	&"sky_watchers": [&"tin_creak", Vector3(-3.3, 5.0, -2.7), &"spanner_chime", Vector3(-3.3, 4.0, -2.7)],
	&"miners_shack": [&"shack_door", Vector3(-2.0, 1.2, 0.3), &"sign_squeak", Vector3(1.5, 3.0, 1.0)],
	&"leaky_tank": [&"tin_creak", Vector3(0.0, 4.5, -1.0)],
	&"flamingo_trailer": [&"shack_door", Vector3(-0.5, 1.2, -1.4)],
	&"throne_row": [&"shack_door", Vector3(-0.3, 1.4, 0.4)],
	&"nose_dive": [&"tin_creak", Vector3(-1.6, 3.0, 0.0)],
	&"spilled_load": [&"tin_creak", Vector3(0.0, 2.0, -1.5)],
	&"tail_end": [&"tin_creak", Vector3(-1.6, 3.0, -1.2)],
	&"school_bus": [&"shack_door", Vector3(-0.6, 1.2, 0.6)],
	&"desert_boat": [&"tin_creak", Vector3(0.3, 1.5, -1.0), &"spanner_chime", Vector3(2.1, 5.0, -1.1)],
}


func setup(finds: Array[Find]) -> void:
	for find: Find in finds:
		if not (LOOPS.has(find.id) or SPEAKS.has(find.id)):
			continue
		var place := hang(find)
		var loops: Array = LOOPS.get(find.id, [])
		for i in range(0, loops.size(), 2):
			goes_on(place, loops[i] as StringName, spot(place, loops[i + 1] as Vector3))
		var speakers: Array = SPEAKS.get(find.id, [])
		for i in range(0, speakers.size(), 2):
			speaks(place, speakers[i] as StringName, spot(place, speakers[i + 1] as Vector3))
