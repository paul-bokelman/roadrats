// Everything that isn't land: characters, animals, props, the truck, buildings. One shader, a .tres per material.
// (Its text, for soft.gdshader and, see-through, ghost.gdshader.)
// Colour = base x vertex colour x picture x the instance's own tint, then painted by hand: brush strokes that follow the
// surface (no UVs: laid on from three sides in the model's own space, so they move with it), paler towards the top, dry-brushed
// and chipped edges (vertex alpha: 1 plain, 0 an edge), and a highlight that is a patch of lighter paint, not a shine.
// Far off all of it fades to the plain colour. One fetch from three sides pays for strokes, patches, wear and chips together.
#include "res://look/shaders/air.gdshaderinc"

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/marks.png (the grain)
uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/paint.png
uniform bool linear_vertex = false;                   // a .glb from Blender's own colours, not from the kit
uniform float rough : hint_range(0.0, 1.0) = 0.55;
uniform float shine : hint_range(0.0, 1.0) = 0.5;     // how strong the painted highlight is
uniform float metal : hint_range(0.0, 1.0) = 0.0;     // chrome: the sky and the ground show in it
uniform float wrap : hint_range(0.0, 1.0) = 0.25;     // how far light creeps round
uniform float rim : hint_range(0.0, 1.0) = 0.35;      // edges turn paler, so a shape reads against anything
uniform float brush : hint_range(0.0, 1.0) = 0.0;     // how much the brush strokes show (0 for what bends: skin, cloth on a body)
uniform float brush_size = 0.55;                      // sheets of strokes per metre
uniform float gradient : hint_range(0.0, 1.0) = 0.5;  // tall things turn paler and warmer towards the top
uniform float mottle : hint_range(0.0, 1.0) = 0.0;    // patches of a lighter and a darker tone, with a painted edge
uniform float mottle_size = 0.6;                      // (no longer read: the patches come with the strokes)
uniform float fade : hint_range(0.0, 1.0) = 0.0;      // what faces up has bleached in the sun
uniform float grain : hint_range(0.0, 1.0) = 0.0;     // wood, along u (UVs in metres)
uniform vec4 worn : source_color = vec4(1.0);         // what shows where the paint has gone
uniform float wear : hint_range(0.0, 1.0) = 0.0;      // how much of an edge is dry-brushed and worn through
uniform float chips : hint_range(0.0, 1.0) = 0.0;     // flakes gone from the faces too
uniform float moonlit : hint_range(0.0, 0.2) = 0.0;   // a faint cream light of its own at night: the statue only, so it is never lost
uniform bool tinted = false;                          // takes the instance's own colour (players)
instance uniform vec4 tint : source_color = vec4(1.0);

varying vec3 place;
varying vec3 way;
varying float rise;        // metres above the model's own origin
varying float streak;      // (for the light: the stroke under this pixel)
varying float glint;

void vertex() {
	place = VERTEX;
	way = NORMAL;
	rise = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - NODE_POSITION_WORLD.y;
}

// The painter's hand at this point: strokes (r) run level on what stands and along x on what lies.
vec4 painted(vec3 p) {
	vec3 w = way * way;
	w *= w;
	w /= w.x + w.y + w.z + 0.0001;
	return texture(paint, p.zy) * w.x + texture(paint, p.xz) * w.y + texture(paint, p.xy) * w.z;
}

void fragment() {
	vec3 colour = base.rgb * (tinted ? tint.rgb : vec3(1.0)) * texture(picture, UV).rgb * (linear_vertex ? COLOR.rgb : to_linear(COLOR.rgb));
	if (grain > 0.0) {
		float line = texture(marks, UV * vec2(0.30, 1.1)).b;
		float fine = fwidth(UV.y) * 60.0;
		colour *= mix(vec3(1.0), mix(vec3(0.62, 0.55, 0.60), vec3(1.10, 1.08, 1.04), smoothstep(0.12, 0.5, line)), grain * (1.0 - smoothstep(0.3, 1.5, fine)));
	}
	float gloss = shine;
	float near = 1.0 - smoothstep(14.0, 55.0, -VERTEX.z);
	vec4 hand = vec4(0.5);
	if (brush + mottle + fade + wear + chips > 0.0) {
		hand = mix(vec4(0.5), painted(place * brush_size), near);
	}
	// Strokes: each a little lighter or darker, the light ones warmer, the dark ones cooler.
	colour *= 1.0 + (hand.r - 0.5) * 0.48 * brush;
	colour *= mix(vec3(1.0), mix(vec3(0.94, 0.98, 1.07), vec3(1.05, 1.01, 0.93), hand.r), brush * 0.7);
	// Patches of two tones, their edge dragged by the brush.
	colour *= mix(1.0, mix(0.89, 1.08, smoothstep(0.44, 0.56, hand.a + (hand.b - 0.5) * 0.14)), mottle);
	if (fade > 0.0) {
		float bleached = fade * smoothstep(0.35, 0.95, way.y + (hand.a - 0.5) * 0.7);
		float grey = dot(colour, vec3(0.3, 0.55, 0.15));
		colour = mix(colour, mix(colour, vec3(grey), 0.35) * 1.18 + 0.05, bleached);
		gloss *= 1.0 - 0.6 * bleached;
	}
	// Paler and warmer towards the top of anything taller than a knee.
	colour = mix(colour, colour * vec3(1.24, 1.17, 1.06) + vec3(0.02, 0.015, 0.0), gradient * smoothstep(0.3, 2.8, rise));
	// Edges: a pale dry brush dragged along them, and here and there worn through.
	float edge = 1.0 - COLOR.a;
	if (wear > 0.0) {
		float dry = smoothstep(0.30, 0.55, hand.b + (wear - 0.5) * 0.5);
		colour = mix(colour, colour * vec3(1.30, 1.24, 1.14) + 0.04, edge * mix(0.45, 1.0, dry));
		colour = mix(colour, worn.rgb, edge * smoothstep(0.62, 0.68, hand.g * 0.7 + hand.a * 0.3 + (wear - 0.5) * 0.4));
	}
	if (chips > 0.0) {
		float gone = hand.g + (chips - 1.0) * 0.22;
		colour = mix(colour, colour * 1.22 + 0.03, smoothstep(0.84, 0.855, gone) * near);      // (a pale rim where it lifts)
		colour = mix(colour, worn.rgb, smoothstep(0.875, 0.89, gone) * near);
	}
	float lit_edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * rim;
	ALBEDO = mix(colour, colour * 1.5 + 0.22, lit_edge);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = gloss * mix(0.22, 0.6, metal);        // (the sky barely shows in paint)
	streak = hand.r;
	glint = gloss;
	EMISSION = vec3(1.0, 0.93, 0.8) * (moonlit * haze_glow.a);
	FOG = haze(VERTEX, INV_VIEW_MATRIX);
#ifdef SEE_THROUGH
	ALPHA = there;
#endif
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), wrap, ALBEDO) * ATTENUATION * LIGHT_COLOR / PI;
	// The highlight is painted: one flat patch of lighter paint in the surface's own colour, its edge broken by the brush.
	float a = ROUGHNESS * ROUGHNESS;
	float toward = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 0.9 / (a * a + 0.004));
	float patch_of = smoothstep(0.40, 0.52, toward + (streak - 0.5) * 0.34) * 0.75 + toward * 0.25;
	vec3 own = mix(vec3(1.0), ALBEDO / max(max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)), 0.001), 0.55);
	SPECULAR_LIGHT += own * patch_of * glint * mix(0.20, 0.9, METALLIC) * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
