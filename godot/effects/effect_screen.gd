class_name EffectScreen
extends CanvasLayer
## What no camera can do: two of everything, the wrong colours, and his eyelids. It lies under the interface, and is not there while nothing ails him.

const LEAST := 0.0004

var _strange := 0.0

@onready var _sheet: ColorRect = $Sheet


## double: how far the second picture is off, of the screen's width. roll: radians. lids: 0 open, 1 shut. white: 0 to 1.
func show_bends(double: float, roll: float, lids: float, white := 0.0) -> void:
	var on := double > LEAST or lids > LEAST or white > LEAST or _strange > LEAST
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
	paint.set_shader_parameter(&"white", white)


## much: 0 to 1. hue: radians round the colour wheel. swims: 0 to 1, how much the picture waves.
func show_strange(much: float, hue: float, now: float, swims: float) -> void:
	if much <= LEAST and _strange <= LEAST:
		return
	_strange = much
	var paint := _sheet.material as ShaderMaterial
	var tuning := Effect.TUNING
	paint.set_shader_parameter(&"hue", hue)
	paint.set_shader_parameter(&"tones", tuning.strange_tones)
	paint.set_shader_parameter(&"flat_", tuning.strange_flat * much)
	paint.set_shader_parameter(&"vivid", 1.0 + (0.2 + sin(now * 0.8) * tuning.strange_breathes) * much)
	paint.set_shader_parameter(&"swims", much * swims * tuning.strange_swims)
	paint.set_shader_parameter(&"wave", now * 0.9)
