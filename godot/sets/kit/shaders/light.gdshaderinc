// The light the crew are drawn with (cast/shaders/vinyl.gdshader), so it falls on the house as it falls on them:
// wrapped, one gentle step, warm where it turns to shadow. Keep the two the same.
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float blobs(vec3 p) {  // soft lumps, one size only
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 toon(vec3 n, vec3 l, vec3 light, float atten) {
	float w = clamp((dot(n, l) + 0.35) / 1.35, 0.0, 1.0);
	float s = mix(w, smoothstep(0.18, 0.62, w), 0.55);
	return s * mix(vec3(1.0, 0.72, 0.66), vec3(1.0), smoothstep(0.0, 0.7, s)) * atten * light / PI;
}
