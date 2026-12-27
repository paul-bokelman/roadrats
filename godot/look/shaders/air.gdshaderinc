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
#endif
