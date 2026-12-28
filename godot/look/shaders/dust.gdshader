shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Specks of dust in the light, round whoever looks: a few hundred points that stay where they are in the world and are
// folded into a box round the camera, so they cost no script and are everywhere. They show most against the sun.
uniform vec3 light : source_color = vec3(0.0);        // the sun's colour times how dusty the air is (DesertAir)
uniform vec3 toward = vec3(0.0, 1.0, 0.0);            // where the light comes from
const float BOX = 22.0;
varying float lit;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float id = fract(home.x * 0.37 + home.z * 0.71 + home.y * 0.13);
	vec3 at = home + vec3(sin(TIME * 0.21 + id * 40.0), sin(TIME * 0.13 + id * 23.0) * 0.6, cos(TIME * 0.17 + id * 31.0)) * 0.7 + vec3(0.25, 0.0, 0.1) * TIME;
	at = CAMERA_POSITION_WORLD + mod(at - CAMERA_POSITION_WORLD + BOX * 0.5, BOX) - BOX * 0.5;
	vec3 out_there = at - CAMERA_POSITION_WORLD;
	float away = length(out_there);
	lit = smoothstep(0.7, 2.2, away) * (1.0 - smoothstep(BOX * 0.3, BOX * 0.5, away));
	lit *= 0.3 + 1.7 * pow(max(dot(out_there / max(away, 0.001), toward), 0.0), 3.0);
	float size = mix(0.014, 0.04, id);
	vec3 corner = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(corner, 1.0);
}

void fragment() {
	ALBEDO = light * lit * (1.0 - smoothstep(0.25, 1.0, length(UV - 0.5) * 2.0));
}
