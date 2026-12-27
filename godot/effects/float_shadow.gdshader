shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// A soft-edged plum disc on the ground.

uniform vec3 shade : source_color = vec3(0.16, 0.08, 0.13);
uniform float most = 0.62;
instance uniform float there = 1.0;     // 0 to 1 (GeometryInstance3D.transparency does nothing in the Basic renderer)

void fragment() {
	ALBEDO = shade;
	ALPHA = there * most * (1.0 - smoothstep(0.72, 1.0, length(UV * 2.0 - 1.0)));
}
