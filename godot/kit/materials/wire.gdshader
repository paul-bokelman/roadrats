shader_type spatial;
// Diamond wire mesh on one flat sheet (UVs in metres): fences, cages. Far away the wires thicken instead of shimmering.
render_mode specular_disabled, cull_disabled;

uniform float mesh = 0.09;          // metres between wires
uniform float wire = 0.0065;        // thickness, metres

void fragment() {
	vec2 slant = vec2(UV.x + UV.y, UV.x - UV.y) / mesh;
	vec2 px = fwidth(slant);
	vec2 away = 0.5 - abs(fract(slant) - 0.5);
	vec2 half_wire = max(vec2(wire / mesh), px * 0.45);
	vec2 covered = 1.0 - smoothstep(half_wire - px * 0.5, half_wire + px * 0.5, away);
	ALPHA = max(covered.x, covered.y);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * (covered.x > covered.y ? 1.0 : 0.78);
	ROUGHNESS = 1.0;
}
