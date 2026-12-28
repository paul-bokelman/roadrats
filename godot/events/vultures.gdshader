shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Vultures that circle: each is one instance of a small flat bird, and all its flying is done here, so nothing of them runs
// in a script. INSTANCE_CUSTOM: the circle's radius in metres, where on it the bird begins (0 to 1), turns a second (its sign
// is the way round), and how far it rises and sinks. A dark shape against the sky at every hour; the haze never takes it.

uniform vec3 colour : source_color = vec3(0.17, 0.10, 0.15);
uniform float banks = 0.42;           // radians, into the turn

void vertex() {
	float turn = (TIME * INSTANCE_CUSTOM.b + INSTANCE_CUSTOM.g) * TAU;
	float way = sign(INSTANCE_CUSTOM.b);
	vec3 out_ = vec3(cos(turn), 0.0, sin(turn));
	vec3 ahead = vec3(-sin(turn), 0.0, cos(turn)) * way;
	vec3 right = cross(vec3(0.0, 1.0, 0.0), ahead);
	float bank = banks * way + 0.12 * sin(TIME * 0.9 + INSTANCE_CUSTOM.g * 40.0);
	float glide = 0.10 * sin(TIME * 2.3 + INSTANCE_CUSTOM.g * 17.0) * abs(VERTEX.x);       // (its wing tips give a little)
	vec2 rolled = vec2(VERTEX.x * cos(bank) - (VERTEX.y + glide) * sin(bank), VERTEX.x * sin(bank) + (VERTEX.y + glide) * cos(bank));
	float rises = INSTANCE_CUSTOM.a * sin(TIME * 0.21 + INSTANCE_CUSTOM.g * 9.0);
	VERTEX = out_ * INSTANCE_CUSTOM.r + vec3(0.0, rises, 0.0) + right * rolled.x + vec3(0.0, rolled.y, 0.0) + ahead * VERTEX.z;
}

void fragment() {
	ALBEDO = colour;
}
