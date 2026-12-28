shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
// One part of the dust devil. It turns, bends in the wind and slides here, so the parts' nodes never move against each other.
// Colour = picture; alpha = the picture's x the vertices'. It takes the day's light from every side alike (dust has no shaded side), so it is
// gold at golden hour and a dark shape against the sky at dusk, and glows only a little.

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
	ALBEDO = seen.rgb;
	EMISSION = seen.rgb * glows;
	ROUGHNESS = 1.0;
	ALPHA = alpha;
}

void light() {
	DIFFUSE_LIGHT += (0.62 + 0.38 * dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
