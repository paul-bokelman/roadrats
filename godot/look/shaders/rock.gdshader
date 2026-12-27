shader_type spatial;
render_mode specular_disabled;
// Mesas, cliffs, boulders. No UVs: layers lie level in the world. Vertex colour: the rock's colour; alpha 0: a worn, paler edge.
#include "res://look/shaders/land.gdshaderinc"

uniform vec4 base : source_color = vec4(1.0);
uniform vec4 dust : source_color = vec4(0.91, 0.75, 0.58, 1.0);
uniform float layer = 2.6;                            // metres, about
varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 rock = to_linear(COLOR.rgb) * base.rgb;
	float round_it = abs(way.x) > abs(way.z) ? world.z : world.x;
	float sway = texture(marks, world.xz * 0.013).r;
	float level = (world.y + sway * 1.6) / layer;
	float band = texture(marks, vec2(round_it * 0.006, level * 0.061)).g;        // wide layers of a lighter and a darker stone
	float thin = texture(marks, vec2(round_it * 0.012, level * 0.29)).g;         // fine lines within them
	float far = smoothstep(60.0, 260.0, -VERTEX.z);
	vec3 colour = rock * mix(vec3(0.80, 0.70, 0.78), vec3(1.14, 1.12, 1.06), smoothstep(0.30, 0.70, band));
	colour *= mix(mix(0.90, 1.06, smoothstep(0.25, 0.6, thin)), 1.0, far);
	float brush = mix(texture(marks, vec2(round_it, world.y) * 0.21).r, 0.5, far);      // (far off it would show as a weave)
	colour *= mix(mix(0.93, 1.06, smoothstep(0.3, 0.7, brush)), 1.0, far);
	colour = mix(colour, rock * 1.22 + 0.05, (1.0 - COLOR.a) * smoothstep(0.15, 0.55, brush));
	float lying = smoothstep(0.62, 0.82, way.y + (brush - 0.5) * 0.28);
	colour = mix(colour, dust.rgb * mix(0.94, 1.04, brush), lying * 0.85);
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), 0.15, vec3(1.0)) * ATTENUATION * LIGHT_COLOR / PI;
}
