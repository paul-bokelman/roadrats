// The desert floor, painted in world space: every mesh that uses it joins the next without a seam.
#include "res://look/shaders/air.gdshaderinc"

uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/marks.png
uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/paint.png: the painter's hand

// ground: the colour the vertex carries. plain: 1 sand, 0 gravel. near: 1 here, 0 far off.
vec3 desert_floor(vec2 at, vec3 ground, float plain, float near) {
	float wide = texture(marks, at * 0.011).r;
	float mid = texture(marks, at.yx * 0.047 + wide * 0.03).r;
	vec3 colour = ground * mix(vec3(0.86, 0.80, 0.84), vec3(1.08, 1.07, 1.04), smoothstep(0.25, 0.75, wide * 0.6 + mid * 0.4));
	if (near > 0.0) {
		float patch_of = texture(marks, at * 0.031 + 0.6).r;
		colour *= mix(1.0, mix(0.93, 1.05, smoothstep(0.35, 0.65, patch_of)), near);         // swept and unswept sand
		float wave = dot(at, vec2(0.83, 0.55)) * 17.0 + texture(marks, at * 0.05).r * 22.0;  // ripples, in fields with bare sand between
		float fine = 1.0 - smoothstep(0.5, 1.8, fwidth(wave));
		colour *= 1.0 + 0.10 * sin(wave + 0.5 * sin(wave)) * fine * near * plain * smoothstep(0.42, 0.70, patch_of);
		vec4 hand = texture(paint, (at + vec2(mid, wide) * 1.4) * vec2(0.055, 0.10));        // long sweeps of the brush, with the wind
		colour *= 1.0 + (hand.r - 0.5) * 0.22 * near;
		colour *= mix(1.0, mix(0.93, 1.05, smoothstep(0.46, 0.54, hand.a + (hand.b - 0.5) * 0.2)), near);                   // two tones, the edge between them dragged
		colour = mix(colour, colour * vec3(1.10, 0.92, 0.80), smoothstep(0.78, 0.81, hand.g) * near * 0.7);                // dabs of a redder sand
		colour = mix(colour, colour * vec3(1.07, 1.06, 1.0) + 0.02, smoothstep(0.78, 0.81, 1.0 - hand.g) * near * 0.75);   // and of a paler one
		float here = smoothstep(0.55, 0.95, texture(marks, at * 0.083 + 0.37).r * 0.7 + (1.0 - plain) * 0.75);
		float grit = smoothstep(0.15, 0.5, texture(marks, at * 1.15).a);                     // specks only: real stones are models
		float light_grit = smoothstep(0.2, 0.6, texture(marks, at.yx * 0.83 + 0.31).a);
		colour *= 1.0 + here * near * (0.10 * light_grit - 0.17 * grit);
	}
	return mix(colour, colour * vec3(0.90, 0.84, 0.84), (1.0 - plain) * 0.6);
}

// The sand at the feet of whoever walks: the brush seen from near. Hard-edged dabs and dry strokes a hand wide (one more
// look at the paint, only within 9 m). close: 1 at the feet, 0 from 9 m.
vec3 desert_close(vec2 at, vec3 colour, float close, float plain) {
	vec4 hand = texture(paint, at * vec2(0.41, 0.73) + 0.21);
	colour *= 1.0 + (hand.b - 0.5) * 0.18 * close;
	colour = mix(colour, colour * vec3(0.87, 0.82, 0.84), smoothstep(0.70, 0.72, hand.g) * close * plain * 0.8);
	return mix(colour, colour * vec3(1.08, 1.07, 1.02) + 0.015, smoothstep(0.72, 0.74, 1.0 - hand.g) * close * 0.85);
}
