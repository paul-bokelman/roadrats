// The desert floor, painted in world space: every mesh that uses it joins the next without a seam.
#include "res://look/shaders/air.gdshaderinc"

uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/marks.png
uniform vec4 stone : source_color = vec4(0.92, 0.68, 0.53, 1.0);

// ground: the colour the vertex carries. plain: 1 sand, 0 gravel. near: 1 here, 0 far off.
vec3 desert_floor(vec2 at, vec3 ground, float plain, float near) {
	float wide = texture(marks, at * 0.011).r;
	float mid = texture(marks, at.yx * 0.047 + wide * 0.03).r;
	vec3 colour = ground * mix(vec3(0.86, 0.80, 0.84), vec3(1.08, 1.07, 1.04), smoothstep(0.25, 0.75, wide * 0.6 + mid * 0.4));
	if (near > 0.0) {
		float drift = texture(marks, (at + vec2(mid, wide) * 0.9) * vec2(0.09, 0.16)).g;    // wind-drawn strokes
		colour *= mix(1.0, mix(0.955, 1.04, smoothstep(0.15, 0.85, drift)), near);
		float here = smoothstep(0.55, 0.9, texture(marks, at * 0.083 + 0.37).r * 0.75 + (1.0 - plain) * 0.7);
		if (here > 0.0) {   // small stones, lit from the sun's side by comparing with a step toward it
			float pebble = texture(marks, at * 0.63).a;
			float toward = texture(marks, at * 0.63 + vec2(0.012, 0.016)).a;
			float body = smoothstep(0.12, 0.30, pebble) * here * near;
			float cast = smoothstep(0.05, 0.4, texture(marks, at * 0.63 + vec2(0.018, 0.024)).a) * (1.0 - body) * here * near;
			colour *= 1.0 - 0.25 * cast;
			colour = mix(colour, stone.rgb * (1.0 + clamp((toward - pebble) * 1.4, -0.30, 0.22)), body * 0.9);
		}
	}
	return mix(colour, colour * vec3(0.90, 0.84, 0.84), (1.0 - plain) * 0.6);
}
