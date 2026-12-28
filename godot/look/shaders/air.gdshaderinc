// What every surface shares: how it takes the light. Soft clay in strong sun.
#ifndef AIR
#define AIR

vec3 to_linear(vec3 c) { // vertex colours are written as sRGB
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

// The sun reaches a little round the corner, and the turn from light to shade glows in the surface's own colour
// (own: white for the land, or a low sun, which only grazes it, would turn all sand red).
vec3 sunlit(float facing, float wrap, vec3 own) {
	float lit = clamp((facing + wrap) / (1.0 + wrap), 0.0, 1.0);
	float turn = smoothstep(0.0, 0.45, lit) * (1.0 - smoothstep(0.45, 0.9, lit));
	vec3 warm = own / max(max(own.r, max(own.g, own.b)), 0.001);
	return lit * mix(vec3(1.0), warm * 1.12, turn * 0.45);
}

// A broad, quiet highlight.
float sheen(vec3 n, vec3 l, vec3 v, float rough) {
	float a = rough * rough;
	float nh = max(dot(n, normalize(l + v)), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	return a * a / (PI * d * d) * max(dot(n, l), 0.0) * 0.25;
}

// The haze: its own colour near, turning to another far off, and glowing toward the sun. DesertAir sets these for the
// whole game (project.godot, shader_globals); every surface ends its fragment() with `FOG = haze(VERTEX, INV_VIEW_MATRIX);`,
// which takes the place of the engine's fog (that one still covers whatever is not drawn by the look's shaders).
global uniform vec4 haze_near;   // rgb: linear, as bright as the sky. a: the most it hides
global uniform vec4 haze_far;    // rgb. a: metres by which the colour has turned
global uniform vec4 haze_span;   // metres where it begins, where it is thickest; the curve; how much it glows toward the sun
global uniform vec4 haze_glow;   // rgb: the sun's light in it. a: how far into the night it is (0 until day 0.85, 1 at night)
global uniform vec4 haze_sun;    // xyz: toward the sun, in the world
vec4 haze(vec3 vertex, mat4 to_world) {
	float far = length(vertex);
	float thick = pow(smoothstep(haze_span.x, haze_span.y, far), haze_span.z) * haze_near.a;
	vec3 colour = mix(haze_near.rgb, haze_far.rgb, smoothstep(haze_span.x, haze_far.a, far));
	float toward = max(dot((to_world * vec4(vertex / max(far, 0.001), 0.0)).xyz, haze_sun.xyz), 0.0);
	toward *= toward; toward *= toward;
	return vec4(colour + haze_glow.rgb * (toward * toward * haze_span.w), thick);
}
#endif
