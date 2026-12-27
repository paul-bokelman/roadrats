shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// A pale rim round something tiny that lies about (ThingDef.glints): near him there is none and it is seen as it is; farther off
// the rim stays about as wide on the screen, so a pill in the sand is still a dot with a light edge.

uniform vec3 rim : source_color = vec3(1.0, 0.97, 0.86);
uniform float wide = 0.0016;          // metres for each metre he is away
uniform float from = 1.2;             // metres: nearer there is none
uniform float whole = 3.5;

void vertex() {
	float far = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	VERTEX += normalize(VERTEX - vec3(0.0, 0.01, 0.0)) * wide * far * smoothstep(from, whole, far);
}

void fragment() {
	ALBEDO = rim;
}
