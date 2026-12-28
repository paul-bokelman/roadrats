shader_type spatial;
render_mode specular_disabled;
// The road and its shoulder in one ribbon. UV.x: metres from the centre line. UV.y: metres along.
// Vertex colour: what the ground beside it has, so the ribbon's outer edge IS that ground.
#include "res://look/shaders/land.gdshaderinc"

uniform float half_width = 3.5;                       // of the hard part
uniform float shoulder = 1.8;                         // over which it turns into the ground beside it
uniform vec4 top : source_color = vec4(0.52, 0.43, 0.43, 1.0);
uniform vec4 beside : source_color = vec4(0.80, 0.62, 0.47, 1.0);   // the driven dirt of the shoulder
uniform vec4 line : source_color = vec4(0.96, 0.72, 0.24, 1.0);
uniform bool lines = true;
uniform float dash = 3.0;                             // metres of line, then two of these without
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float near = 1.0 - smoothstep(25.0, 90.0, -VERTEX.z);
	vec3 ground = desert_floor(world.xz, to_linear(COLOR.rgb), COLOR.a, near);
	float close = 1.0 - smoothstep(2.5, 9.0, -VERTEX.z);       // (as the sand does, or the shoulder shows a seam)
	if (close > 0.0) {
		ground = desert_close(world.xz, ground, close, COLOR.a);
	}
	float across = abs(UV.x);
	float px = fwidth(UV.x);
	float ragged = texture(marks, UV * vec2(0.05, 0.11)).r * 0.6 + texture(marks, UV.yx * 0.43).r * 0.4;   // 0..1
	float wide = texture(marks, UV.yx * vec2(0.021, 0.06)).r;
	vec3 hard = top.rgb * mix(vec3(0.88, 0.87, 0.92), vec3(1.12, 1.09, 1.05), smoothstep(0.25, 0.75, wide * 0.65 + ragged * 0.35));
	hard *= 1.0 + (texture(paint, UV.yx * vec2(0.07, 0.26)).r - 0.5) * 0.13 * near;                 // rolled on along the road
	hard *= 1.0 + 0.10 * exp(-pow((across - half_width * 0.5) / 0.55, 2.0)) - 0.08 * exp(-pow(across / 0.5, 2.0));   // polished by tyres, oily between
	hard = mix(hard, beside.rgb * 0.92, smoothstep(0.58, 0.95, ragged + (across / half_width - 0.75) * 0.55) * 0.55);   // blown sand
	if (lines) {
		float along = mod(UV.y, dash * 3.0);
		float mid = (1.0 - smoothstep(0.065 - px, 0.075 + px, across)) * smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(dash - 0.06, dash, along));
		float side = 1.0 - smoothstep(0.045 - px, 0.055 + px, abs(across - (half_width - 0.28)));
		float left = smoothstep(0.10, 0.30, texture(marks, UV * vec2(0.9, 0.23)).r);     // worn through here and there
		hard = mix(hard, line.rgb, mid * left * 0.92);
		hard = mix(hard, vec3(0.86, 0.80, 0.72), side * left * 0.7);
	}
	float crumble = across + (ragged - 0.5) * 0.5;
	float on_dirt = smoothstep(half_width - 0.07 - px, half_width + 0.07 + px, crumble);
	float lip = on_dirt * (1.0 - smoothstep(half_width, half_width + 0.32, crumble));
	vec3 dirt = mix(beside.rgb, ground, 0.35) * mix(0.92, 1.06, ragged) * (1.0 - 0.22 * lip);
	dirt = mix(dirt, ground, smoothstep(half_width + shoulder * 0.2, half_width + shoulder, across + ragged * 0.9));
	ALBEDO = mix(hard, dirt, on_dirt);
	ROUGHNESS = 1.0;
	FOG = haze(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), 0.12, vec3(1.0)) * ATTENUATION * LIGHT_COLOR / PI;
}
