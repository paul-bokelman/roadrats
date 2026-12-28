shader_type sky;
// The sky people see, and, into the light it gives (the radiance map), a simpler one: blue from above, warm sand from below.
// It holds still: anything that moved would redraw the light every frame.
uniform sampler2D clouds : filter_linear, repeat_enable, hint_default_black;   // look/textures/clouds.png
uniform vec3 high : source_color;
uniform vec3 middle : source_color;
uniform vec3 low : source_color;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_shade : source_color;
uniform vec3 glow : source_color;                     // round the sun
uniform float glow_size = 8.0;                        // smaller = wider
uniform float sun_size = 0.022;                       // radians
uniform vec3 disc : source_color = vec3(1.0, 0.97, 0.88);
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);           // where the sun is, also under the horizon (the light may be the moon's)
uniform vec3 moon_way = vec3(0.0, 1.0, 0.0);
uniform float moon = 0.0;                             // how much of it is there
uniform float stars = 0.0;
uniform float cloud_turn = 0.0;                       // radians: where the clouds' lit side is
uniform vec3 fill_above : source_color;               // what shade is filled with
uniform vec3 fill_side : source_color;
uniform vec3 fill_below : source_color;               // the ground throwing light back
uniform float brightness = 1.3;                       // over 1: the tone mapper takes it back. The haze has the same (desert_air.gd)

// Dots of paint: one to a cell of each side of a cube round the eye, most cells empty.
float starlight(vec3 d) {
	vec3 a = abs(d);
	vec2 uv;
	float side;
	if (a.y >= a.x && a.y >= a.z) { uv = d.xz / a.y; side = 1.0; }
	else if (a.x >= a.z) { uv = d.zy / a.x; side = 2.0 + sign(d.x); }
	else { uv = d.xy / a.z; side = 5.0 + sign(d.z); }
	uv *= 26.0;
	vec2 cell = floor(uv);
	vec3 h = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)) + side * 17.0, dot(cell, vec2(269.5, 183.3)) + side * 31.0, dot(cell, vec2(419.2, 371.9)) + side * 7.0)) * 43758.5453);
	float size = 0.03 + 0.09 * h.z * h.z * h.z;
	float there = 1.0 - smoothstep(size * 0.5, size, length(uv - cell - 0.2 - 0.6 * h.xy));
	return there * step(0.62, h.z) * (0.3 + 0.7 * h.x * h.x);
}

void sky() {
	float up = EYEDIR.y;
	if (AT_CUBEMAP_PASS) {
		vec3 fill = mix(fill_side, fill_above, smoothstep(0.0, 0.75, up));
		COLOR = mix(fill, fill_below, smoothstep(0.05, -0.45, up));
	} else {
		float at = max(up, 0.0);
		vec3 colour = mix(low, middle, smoothstep(0.0, 0.26, at));
		colour = mix(colour, high, smoothstep(0.12, 0.85, at));
		float toward = max(dot(EYEDIR, sun_way), 0.0);
		float set = smoothstep(0.04, -0.10, sun_way.y);                       // the sun is down: its glow lies along the horizon
		colour += glow * (pow(toward, glow_size) * 0.45 + pow(toward, glow_size * 14.0) * 0.5) * mix(1.0, 1.6 * (1.0 - smoothstep(0.0, 0.42, up)), set) * smoothstep(-0.30, -0.05, sun_way.y);
		colour += vec3(0.80, 0.88, 1.0) * starlight(EYEDIR) * stars * smoothstep(0.02, 0.30, up);
		float by_moon = dot(EYEDIR, moon_way);
		float face = smoothstep(cos(0.042), cos(0.038), by_moon);
		float bite = smoothstep(cos(0.040), cos(0.035), dot(EYEDIR, normalize(moon_way + vec3(0.016, 0.012, 0.0))));
		colour += vec3(0.42, 0.52, 0.80) * pow(max(by_moon, 0.0), 260.0) * 0.35 * moon;
		colour = mix(colour, vec3(1.0, 0.98, 0.90) * 1.7, face * (1.0 - bite * 0.93) * moon);
		float across = atan(EYEDIR.x, -EYEDIR.z) + cloud_turn;
		vec2 uv = vec2(across / TAU + 0.5, 1.0 - asin(clamp(up, -1.0, 1.0)) / radians(64.0));
		vec3 cloud = textureLod(clouds, uv, 0.0).rgb * step(0.0, uv.y) * step(uv.y, 1.0);
		vec3 puff = mix(cloud_shade, cloud_lit * 1.4, smoothstep(0.12, 0.95, cloud.r));   // (over 1: the tone mapper takes it back to white)
		puff += glow * cloud.b * pow(toward, 6.0) * 0.6;
		puff = mix(puff, low, 0.45 * (1.0 - smoothstep(0.03, 0.28, at)));     // far clouds sink into the haze
		float sun_disc = smoothstep(cos(sun_size), cos(sun_size * 0.8), dot(EYEDIR, sun_way));
		colour = mix(colour, disc * 2.2, sun_disc);
		colour = mix(colour, puff, cloud.g);
		COLOR = colour * brightness;
	}
}
