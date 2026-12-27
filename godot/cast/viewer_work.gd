class_name ViewerWork
extends RefCounted
## For the viewer: what the guy does with a broom, a cloth, a bottle and a pill.


## broom: he sweeps, holds it up from 1.5 s on and strikes every second; drink: a bottle, then a pill.
static func act(figure: Figure, what: String, time: float, things: Array[Node3D]) -> void:
	figure.twist = 0.0
	if what == "wipe":
		figure.wipe(0.72)
	elif what == "drink":
		var beat := fmod(time, 3.0)
		figure.drinks = move_toward(figure.drinks, 1.0 if beat > 0.4 and beat < 1.2 or beat > 1.9 and beat < 2.6 else 0.0, 0.08)
		if figure.drinks > 0.0:
			figure.to_mouth(Figure.Hand.RIGHT, 0.07 if beat < 1.5 else 0.0)
		else:
			figure.hold_out(Figure.Hand.RIGHT)
	else:
		var beat := fmod(maxf(time - 1.5, 0.0), 1.0)
		var swing := -smoothstep(0.0, 0.45, beat) + 2.0 * smoothstep(0.5, 0.68, beat) - smoothstep(0.8, 1.0, beat)
		figure.twist = swing * 0.6
		var broom := figure.hold_broom(smoothstep(1.2, 1.6, time), swing)
		things[2].visible = true
		things[2].global_transform = broom * Transform3D(Basis.from_scale(Vector3(0.5, 8.5, 0.5)), Vector3(0.0, -0.2, 0.0))
		things[0].visible = true
		things[0].global_transform = broom * Transform3D(Basis.from_scale(Vector3(0.6, 0.6, 0.25)), Vector3(0.0, -0.75, 0.0))
