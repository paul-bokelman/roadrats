shader_type spatial;
render_mode specular_disabled;
// Open ground. No UVs. Vertex colour: the ground's colour; alpha 1 plain sand, 0 gravel.
#include "res://look/shaders/land.gdshaderinc"

uniform vec4 base : source_color = vec4(1.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float near = 1.0 - smoothstep(25.0, 90.0, -VERTEX.z);
	float close = 1.0 - smoothstep(2.5, 9.0, -VERTEX.z);
	vec3 colour = desert_floor(world.xz, to_linear(COLOR.rgb) * base.rgb, COLOR.a, near);
	ALBEDO = close > 0.0 ? desert_close(world.xz, colour, close, COLOR.a) : colour;
	ROUGHNESS = 1.0;
	FOG = haze(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), 0.12, vec3(1.0)) * ATTENUATION * LIGHT_COLOR / PI;
}
