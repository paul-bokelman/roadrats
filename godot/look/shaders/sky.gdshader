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
uniform vec3 fill_above : source_color;               // what shade is filled with
uniform vec3 fill_side : source_color;
uniform vec3 fill_below : source_color;               // the ground throwing light back
uniform float brightness = 1.3;                       // over 1: the tone mapper takes it back. The haze has the same (desert_air.gd)

void sky() {
	float up = EYEDIR.y;
	if (AT_CUBEMAP_PASS) {
		vec3 fill = mix(fill_side, fill_above, smoothstep(0.0, 0.75, up));
		COLOR = mix(fill, fill_below, smoothstep(0.05, -0.45, up));
	} else {
		float at = max(up, 0.0);
		vec3 colour = mix(low, middle, smoothstep(0.0, 0.26, at));
		colour = mix(colour, high, smoothstep(0.12, 0.85, at));
		float toward = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		colour += glow * (pow(toward, glow_size) * 0.45 + pow(toward, glow_size * 14.0) * 0.5);
		float across = atan(EYEDIR.x, -EYEDIR.z) - atan(LIGHT0_DIRECTION.x, -LIGHT0_DIRECTION.z);
		vec2 uv = vec2(across / TAU + 0.5, 1.0 - asin(clamp(up, -1.0, 1.0)) / radians(64.0));
		vec3 cloud = textureLod(clouds, uv, 0.0).rgb * step(0.0, uv.y) * step(uv.y, 1.0);
		vec3 puff = mix(cloud_shade, cloud_lit * 1.4, smoothstep(0.12, 0.95, cloud.r));   // (over 1: the tone mapper takes it back to white)
		puff += glow * cloud.b * pow(toward, 6.0) * 0.6;
		puff = mix(puff, low, 0.45 * (1.0 - smoothstep(0.03, 0.28, at)));     // far clouds sink into the haze
		float disc = smoothstep(cos(sun_size), cos(sun_size * 0.8), dot(EYEDIR, LIGHT0_DIRECTION));
		colour = mix(colour, vec3(1.0, 0.97, 0.88) * 2.2, disc);
		colour = mix(colour, puff, cloud.g);
		COLOR = colour * brightness;
	}
}
