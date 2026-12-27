shader_type spatial;
// Lamps, tubes, screens and lit windows: flat painted light. COLOR.a: how bright (1 = 4x).
render_mode unshaded, shadows_disabled;
uniform float power = 1.0;  // flickers
varying vec3 paint;
void vertex() { paint = pow(COLOR.rgb, vec3(2.2)) * COLOR.a * 4.0; }
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = paint * mix(0.70, 1.08, smoothstep(0.25, 0.75, f)) * power;
}
