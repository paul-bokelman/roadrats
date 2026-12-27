shader_type spatial;
// The painted look of every kit model: the colour is in the vertices, this lays the brush marks on it.
// Two or three flat tones, dry-brushed edges, no shine. Restyle the whole game here and in the .tres files beside it.
render_mode specular_disabled;

uniform sampler2D brush : filter_linear_mipmap_anisotropic, repeat_enable; // four fields: tools/kit/brush.py
uniform bool in_world = false;      // paint runs on from piece to piece (never for things that move)
uniform float marks = 0.7;          // brush sheets per metre
uniform float contrast = 1.0;       // how far the tones are apart
uniform float grain = 0.0;          // wood grain
uniform float blocks = 0.0;         // painted blockwork
uniform float cracks = 0.0;
uniform float damp = 0.0;           // how high the dark climbs from the floor, in metres
uniform float edge = 1.0;           // dry-brushed edges: how much of an edge catches it
uniform vec4 edge_tint : source_color = vec4(1.0);
uniform float edge_mix = 0.0;       // 0 = a lighter tone of the same paint, 1 = edge_tint (bare metal, rust)
uniform float chips = 0.0;          // how much paint has come off the flat faces, showing edge_tint

varying vec3 world;
varying vec3 facing;
varying float height;

void vertex() {
	height = VERTEX.y;
	if (in_world) {
		world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		facing = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

float step_at(float at, float field) { // where one tone stops: hard, but never jagged
	float soft = fwidth(field) * 0.6 + 0.012;
	return smoothstep(at - soft, at + soft, field);
}

void fragment() {
	bool lying = in_world && facing.y > 0.6;
	vec2 uv = UV;
	if (in_world) {
		uv = lying ? world.xz : (facing.x > facing.z ? world.zy : world.xy);
	}
	vec4 field = texture(brush, uv * marks);
	vec3 paint = to_linear(COLOR.rgb);
	vec3 low = paint * mix(vec3(1.0), vec3(0.70, 0.68, 0.84), contrast);
	vec3 high = paint * mix(1.0, 1.20, contrast);
	vec3 col = mix(mix(low, paint, step_at(0.30, field.r)), high, step_at(0.80, field.g));

	if (blocks > 0.0) { // half-metre blocks; most of the wall is just wall, here and there one is picked out
		vec2 b = uv / vec2(0.5, 0.25);
		b.x += mod(floor(b.y), 2.0) * 0.5;
		vec2 to_edge = (0.5 - abs(fract(b) - 0.5)) * vec2(0.5, 0.25);
		float px = max(fwidth(uv.x), fwidth(uv.y));
		float joint = 1.0 - smoothstep(0.008, 0.012 + px, min(to_edge.x, to_edge.y));
		float pick = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 437.58);
		col *= mix(1.0, 0.86 + 0.26 * pick, blocks * step(0.6, pick));
		col *= 1.0 - blocks * joint * (0.16 + 0.22 * step_at(0.55, field.g)) * (1.0 - smoothstep(0.02, 0.08, px));
	}
	if (grain > 0.0) {
		float line = texture(brush, uv * vec2(0.35, 1.4)).b;
		col *= mix(vec3(1.0), vec3(0.68, 0.62, 0.68), grain * step_at(0.68, line));
	}
	if (cracks > 0.0) {
		col *= 1.0 - cracks * step_at(0.90, texture(brush, uv * 0.11).a) * step_at(0.55, texture(brush, uv * 0.09).g);
	}
	if (damp > 0.0 && !lying) {
		float wet = 1.0 - step_at(clamp(1.0 - height / damp, 0.0, 1.0) * 0.95, texture(brush, uv * vec2(0.5, 0.12)).r);
		col = mix(col, col * vec3(0.66, 0.62, 0.80), wet * step(height, damp));
	}
	vec3 tint = OUTPUT_IS_SRGB ? to_linear(edge_tint.rgb) : edge_tint.rgb;
	vec3 worn = mix(paint * 1.45 + 0.012, tint, edge_mix);
	float brushed = COLOR.a * edge * step_at(0.38, field.g * 0.6 + field.r * 0.4);
	float chipped = chips > 0.0 ? step_at(1.0 - chips, texture(brush, uv * marks * 1.9 + 0.37).r) : 0.0;
	col = mix(col, worn, max(brushed, chipped));

	ALBEDO = OUTPUT_IS_SRGB ? pow(col, vec3(1.0 / 2.2)) : col; // (the Compatibility renderer lights screen colours)
	ROUGHNESS = 1.0;
}

void light() { // soft and simple
	DIFFUSE_LIGHT += smoothstep(-0.08, 0.62, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
