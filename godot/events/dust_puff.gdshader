shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, fog_disabled, skip_vertex_transform;
// A puff of dust: a chunky, soft-edged cloud that always faces the camera. Colour and alpha: the particle's.

uniform sampler2D marks : filter_linear_mipmap, repeat_enable; // look/textures/marks.png
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform float glow = 0.3;
uniform float most = 0.72;
uniform vec3 shade : source_color = vec3(0.66, 0.37, 0.28);     // its underside

varying float seed;
varying float up;

void vertex() {
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float turn = seed * 6.283 + TIME * (seed - 0.5) * 0.7;
	float size = length(MODEL_MATRIX[0].xyz);
	vec2 at = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	up = at.y / max(size, 0.001);
	vec4 middle = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	VERTEX = (middle + vec4(at, 0.0, 0.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec2 out_from = UV * 2.0 - 1.0;
	float lumps = texture(marks, UV * 0.35 + vec2(seed * 7.0, seed * 3.0)).r;
	float body = 1.0 - smoothstep(0.45, 0.95, length(out_from) + (lumps - 0.5) * 0.7);
	body *= 1.0 - smoothstep(0.75, 1.0, length(out_from));       // (nothing left where the square ends)
	float depth = texture(depth_picture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float room = VERTEX.z - behind.z / behind.w;
	vec3 colour = mix(shade, COLOR.rgb, smoothstep(-0.42, 0.18, up + (lumps - 0.5) * 0.5));
	ALBEDO = colour;
	EMISSION = colour * glow;
	ALPHA = body * COLOR.a * most * clamp(room / 0.8, 0.0, 1.0) * smoothstep(0.6, 3.0, -VERTEX.z);
}
void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.22;
}
