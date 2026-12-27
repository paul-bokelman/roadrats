shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Telephone wires: they keep at least a thin line's width on the screen, and fade with distance instead of flickering.
uniform vec4 tint : source_color = vec4(0.23, 0.17, 0.24, 1.0);
varying float thin;

void vertex() {
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float least = away * 0.7 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]) * 2.0;
	thin = clamp(0.016 / max(least, 0.0001), 0.0, 1.0);
	VERTEX += NORMAL * max(least, 0.016);
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = mix(0.25, 1.0, thin);
	ROUGHNESS = 1.0;
}
