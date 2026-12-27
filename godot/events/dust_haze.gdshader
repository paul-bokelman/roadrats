shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Inside the dust devil: everything more than a few metres away is lost in flying sand. A quad over the whole picture.

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;
uniform vec3 dust : source_color = vec3(0.86, 0.60, 0.41);
uniform float strength = 0.0;
uniform float sight = 5.0;            // metres
uniform float clock = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_picture, SCREEN_UV).r;
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float away = length(there.xyz / there.w);
	vec4 near = texture(picture, SCREEN_UV * vec2(0.55, 0.8) + vec2(clock * 1.1, clock * 0.12));
	vec4 far = texture(picture, SCREEN_UV * vec2(1.3, 1.7) + vec2(clock * 0.7, 0.3 - clock * 0.05));
	float lost = 1.0 - exp(-max(away - 1.2, 0.0) / sight);
	ALBEDO = mix(dust, mix(near.rgb, far.rgb, 0.5), 0.45);
	ALPHA = strength * clamp(lost * 0.96 + (near.r - 0.6) * 0.25 * smoothstep(1.0, 4.0, away), 0.0, 0.97);
}
