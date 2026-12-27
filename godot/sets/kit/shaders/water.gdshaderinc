// Standing water at night, painted: what lies in it is the sky, the dark row of houses round the yard and their lit
// windows, drawn out long. Needs light.gdshaderinc. r: the way the eye goes on after the water, in the world.
vec3 painted_sky(vec3 r) {
	float up = max(r.y, 0.0);
	vec3 c = mix(vec3(0.050, 0.058, 0.215), vec3(0.012, 0.016, 0.085), smoothstep(0.10, 0.75, up));
	float cloud = blobs(vec3(r.x * 2.6 / (up + 0.35), 3.0, r.z * 1.5 / (up + 0.35)));
	c = mix(c, vec3(0.052, 0.058, 0.190), smoothstep(0.56, 0.60, cloud) * smoothstep(0.25, 0.45, up) * 0.75);
	float round_ = atan(r.x, r.z) * 8.0;
	float house = floor(round_);
	float roof = mix(0.20, 0.46, hash(vec3(house, 1.0, 5.0)));
	float in_house = 1.0 - smoothstep(roof - 0.012, roof + 0.012, up);
	vec3 wall = mix(vec3(0.020, 0.015, 0.046), vec3(0.036, 0.020, 0.044), hash(vec3(house, 2.0, 7.0)));
	vec2 q = vec2(round_ * 3.0, up / 0.085);
	vec2 f = abs(fract(q) - 0.5);
	float lit = step(0.80, hash(vec3(floor(q), 4.0))) * step(up, roof - 0.05);
	float pane = (1.0 - smoothstep(0.20, 0.29, f.x)) * (1.0 - smoothstep(0.34, 0.46, f.y));
	wall = mix(wall, vec3(0.34, 0.150, 0.060), pane * lit * 0.8);
	return mix(c, wall, in_house);
}

// p: metres along the ground. eye: from the ground to the eye, in the world. Returns the colour, and how much hides what lies under it.
vec4 water(vec2 p, vec3 eye, float t) {
	vec2 lean = vec2(blobs(vec3(p * 3.1, t * 0.35)), blobs(vec3(p.yx * 3.1 + 9.0, t * 0.35))) - 0.5;
	vec3 n = normalize(vec3(lean.x, 0.0, lean.y) * 0.075 * clamp(eye.y, 0.12, 1.0) + vec3(0.0, 1.0, 0.0));
	float flatly = 1.0 - clamp(dot(eye, n), 0.0, 1.0);
	vec3 r = reflect(-eye, n);
	return vec4(painted_sky(r), mix(0.55, 0.96, smoothstep(0.05, 0.75, flatly)));
}
