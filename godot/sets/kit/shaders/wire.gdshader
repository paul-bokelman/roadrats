shader_type spatial;
// Wire fence on a flat patch (SetKit.wire): fat diamonds up close, an even veil from afar, so that it never crawls.
//   UV: metres on the patch
render_mode cull_disabled, shadows_disabled, specular_disabled, depth_draw_never;
#include "res://sets/kit/shaders/light.gdshaderinc"
varying vec3 paint;
void vertex() { paint = pow(COLOR.rgb, vec3(2.2)); }
void fragment() {
	vec2 p = UV / 0.115;
	vec2 g = abs(fract(vec2(p.x + p.y, p.x - p.y)) - 0.5);
	float w = max(fwidth(p.x + p.y), fwidth(p.x - p.y));
	float wire = smoothstep(0.425 - w, 0.445, max(g.x, g.y));
	ALBEDO = paint;
	ALPHA = mix(wire, 0.22, smoothstep(0.25, 0.8, w));
}
void light() { DIFFUSE_LIGHT += toon(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION); }
