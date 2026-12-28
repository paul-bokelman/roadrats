shader_type spatial;
render_mode specular_disabled;
// Mesas, cliffs, boulders, painted: strata in a few flat tones whose edges a dry brush has dragged, level in the world; a pale
// cap of dust on whatever lies flat, with a ragged edge; strokes and a few dabs of redder and bluer rock up close. Far off only
// the strata and the cap are left, so nothing shows as a weave. No UVs.
// Vertex colour: the rock's colour; alpha 0: a worn, paler edge.
#include "res://look/shaders/land.gdshaderinc"

uniform vec4 base : source_color = vec4(1.0);
uniform vec4 dust : source_color = vec4(0.95, 0.78, 0.50, 1.0);   // gold sand; it takes a third of the rock's own colour, so it is never snow
uniform float layer = 2.6;                            // metres, about
varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 rock = to_linear(COLOR.rgb) * base.rgb;
	float far = smoothstep(60.0, 260.0, -VERTEX.z);
	float round_it = dot(world.xz, vec2(0.8, 0.6));        // (one measure round every rock: a switch by the way it faces would cut the strata into tiles)
	float turned = smoothstep(0.35, 0.65, abs(way.x) / (abs(way.x) + abs(way.z) + 0.0001));
	vec4 hand = mix(texture(paint, vec2(world.x, world.y * 1.5) * 0.13), texture(paint, vec2(world.z, world.y * 1.5) * 0.13), turned);
	hand = mix(hand, vec4(0.5), far);
	float sway = texture(marks, world.xz * 0.013).r;
	float level = (world.y + sway * 1.6) / layer;
	float band = texture(marks, vec2(round_it * 0.006, level * 0.061)).g + (hand.b - 0.5) * 0.09;
	float soft = max(0.012, fwidth(band) * 1.5);
	vec3 tone = mix(vec3(0.72, 0.60, 0.69), vec3(0.91, 0.85, 0.88), smoothstep(0.22 - soft, 0.22 + soft, band));     // four strata
	tone = mix(tone, vec3(1.07, 1.05, 1.0), smoothstep(0.50 - soft, 0.50 + soft, band));
	tone = mix(tone, vec3(1.23, 1.17, 1.05), smoothstep(0.80 - soft, 0.80 + soft, band));
	vec3 colour = rock * tone;
	float thin = texture(marks, vec2(round_it * 0.012, level * 0.29)).g;         // fine lines within them
	colour *= mix(mix(0.91, 1.05, smoothstep(0.25, 0.6, thin)), 1.0, far);
	colour *= 1.0 + (hand.r - 0.5) * 0.22;
	colour *= mix(vec3(0.95, 0.97, 1.06), vec3(1.05, 1.02, 0.94), hand.r);
	colour = mix(colour, colour * vec3(1.14, 0.90, 0.84), smoothstep(0.86, 0.875, hand.g) * 0.7);
	colour = mix(colour, colour * vec3(0.84, 0.82, 1.03), smoothstep(0.86, 0.875, 1.0 - hand.g) * 0.6);
	colour = mix(colour, rock * 1.25 + 0.05, (1.0 - COLOR.a) * smoothstep(0.25, 0.5, hand.b));
	float lying = smoothstep(0.62, 0.67, way.y + (hand.b - 0.5) * 0.36);
	colour = mix(colour, mix(dust.rgb, rock * 1.3 + 0.05, 0.35) * mix(0.93, 1.05, hand.r), lying * 0.9);
	ALBEDO = colour;
	ROUGHNESS = 1.0;
	FOG = haze(VERTEX, INV_VIEW_MATRIX);
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), 0.15, vec3(1.0)) * ATTENUATION * LIGHT_COLOR / PI;
}
