class_name EffectScreen
extends CanvasLayer
## What no camera can do: two of everything, and his eyelids. It lies under the interface, and is not there while nothing ails him.

const LEAST := 0.0004

@onready var _sheet: ColorRect = $Sheet


## double: how far the second picture is off, of the screen's width. roll: radians. lids: 0 open, 1 shut.
func show_bends(double: float, roll: float, lids: float) -> void:
	var on := double > LEAST or lids > LEAST
	if on != visible:
		visible = on
	if not on:
		return
	var paint := _sheet.material as ShaderMaterial
	var full := Effect.TUNING.sees_double
	paint.set_shader_parameter(&"apart", Vector2(double, double * 0.22))
	paint.set_shader_parameter(&"turn", roll * 0.12 + double * 0.5)
	paint.set_shader_parameter(&"second", Effect.TUNING.second_picture * smoothstep(0.0, full * 0.5, double))
	paint.set_shader_parameter(&"lids", lids)
