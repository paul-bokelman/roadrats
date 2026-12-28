shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, fog_disabled;
// One part of the dust devil. It turns, bends in the wind and slides here, so the parts' nodes never move against each other.
// Colour = picture; alpha = the picture's x the vertices'. It takes the day's light from every side alike (dust has no shaded side), so it is
// gold at golden hour, and glows only a little. Its outline holds at every hour: where a ring turns away from the eye it is
// paler than the air and lit by itself, and its core is darker than the air; the haze never takes it (it is dust itself).

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float foot = 0.0;             // height of the part's own foot
uniform float turns = 0.4;            // a second
uniform float slides = 0.0;           // of v, a second
uniform float sways = 1.0;            // 0: it lies on the ground
uniform bool whole = false;           // it is moved as one piece (the rings)
uniform bool is_core = false;
uniform float clock = 0.0;
uniform float width = 1.0;
uniform float up_to = 20.0;           // it is seen below this height
uniform float above = -10.0;          // and over this one
uniform float strength = 1.0;
uniform float glows = 0.14;           // of its colour, whatever the light
uniform vec2 lean = vec2(0.0);        // its top trails behind, in metres
uniform vec3 edge : source_color = vec3(1.0, 0.95, 0.86);    // the air's own colour, paler: DustDevilLook takes it from the hour
uniform float edge_glows = 0.5;       // of that, at its very outline, whatever the light
uniform float edge_shows = 1.0;       // how much of that edge there is: little in bright air, where its own colour is the stronger shape
uniform float core_dark = 0.55;       // of the core's colour

varying float high;

vec2 bent(float y) {
	float k = pow(max(y, 0.0) / 13.0, 1.5) * sways;
	return vec2(1.3 * k * sin(1.1 * clock + 0.35 * y) + 1.1 * k, 0.95 * k * cos(0.8 * clock + 0.30 * y)) + lean * k;
}

void vertex() {
	high = foot + VERTEX.y;
	float a = clock * turns * TAU;
	mat2 round_ = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = round_ * VERTEX.xz * width + bent(whole ? foot + 1.5 : high);
	NORMAL.xz = round_ * NORMAL.xz;
}

void fragment() {
	vec4 seen = texture(picture, UV + vec2(0.0, slides * clock));
	float alpha = seen.a * COLOR.a * strength;
	alpha *= 1.0 - smoothstep(up_to - 3.0, up_to, high);
	alpha *= smoothstep(above - 2.0, above, high);
	alpha *= smoothstep(0.8, 3.5, -VERTEX.z);
	if (is_core) {
		alpha *= smoothstep(0.05, 0.75, abs(dot(normalize(NORMAL), VIEW)));
	}
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	rim *= rim;
	vec3 colour = is_core ? seen.rgb * core_dark : mix(seen.rgb, edge, rim * 0.75 * edge_shows);
	ALBEDO = colour;
	EMISSION = colour * glows + (is_core ? vec3(0.0) : edge * rim * edge_glows * edge_shows);
	ROUGHNESS = 1.0;
	ALPHA = alpha;
}

void light() {
	DIFFUSE_LIGHT += (0.44 + 0.56 * dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
