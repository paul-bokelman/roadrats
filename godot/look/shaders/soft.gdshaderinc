// Everything that isn't land: characters, animals, props, the truck, buildings. One shader, a .tres per material.
// (Its text, for soft.gdshader and, see-through, ghost.gdshader.)
// Colour = base x vertex colour x picture x the instance's own tint. Vertex alpha: 1 plain, 0 a worn edge.
#include "res://look/shaders/air.gdshaderinc"

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white; // look/textures/marks.png
uniform bool linear_vertex = false;                   // a .glb from Blender's own colours, not from the kit
uniform float rough : hint_range(0.0, 1.0) = 0.55;
uniform float shine : hint_range(0.0, 1.0) = 0.5;     // how strong the highlight and the sky in it are
uniform float metal : hint_range(0.0, 1.0) = 0.0;     // chrome: the sky and the ground show in it
uniform float wrap : hint_range(0.0, 1.0) = 0.25;     // how far light creeps round
uniform float rim : hint_range(0.0, 1.0) = 0.35;      // edges turn paler, so a shape reads against anything
uniform float mottle : hint_range(0.0, 1.0) = 0.0;    // big soft patches of a lighter and a darker tone
uniform float mottle_size = 0.6;                      // sheets per metre
uniform float fade : hint_range(0.0, 1.0) = 0.0;      // what faces up has bleached in the sun
uniform float grain : hint_range(0.0, 1.0) = 0.0;     // wood, along u (UVs in metres)
uniform vec4 worn : source_color = vec4(1.0);         // what shows where an edge has worn
uniform float wear : hint_range(0.0, 1.0) = 0.0;      // how much of an edge is worn
uniform bool tinted = false;                          // takes the instance's own colour (players)
instance uniform vec4 tint : source_color = vec4(1.0);

varying vec3 place;
varying vec3 way;

void vertex() {
	place = VERTEX;
	way = NORMAL;
}

float patches(vec3 p) {
	vec3 w = way * way;
	w *= w;
	w /= w.x + w.y + w.z + 0.0001;
	return texture(marks, p.zy).r * w.x + texture(marks, p.xz).r * w.y + texture(marks, p.xy).r * w.z;
}

void fragment() {
	vec3 colour = base.rgb * (tinted ? tint.rgb : vec3(1.0)) * texture(picture, UV).rgb * (linear_vertex ? COLOR.rgb : to_linear(COLOR.rgb));
	if (grain > 0.0) {
		float line = texture(marks, UV * vec2(0.30, 1.1)).b;
		float fine = fwidth(UV.y) * 60.0;
		colour *= mix(vec3(1.0), mix(vec3(0.62, 0.55, 0.60), vec3(1.10, 1.08, 1.04), smoothstep(0.12, 0.5, line)), grain * (1.0 - smoothstep(0.3, 1.5, fine)));
	}
	float gloss = shine;
	if (mottle > 0.0 || fade > 0.0) {
		float field = patches(place * mottle_size);
		colour *= mix(vec3(1.0), mix(vec3(0.84, 0.80, 0.88), vec3(1.10, 1.08, 1.04), smoothstep(0.25, 0.75, field)), mottle);
		float bleached = fade * smoothstep(0.35, 0.95, way.y + (field - 0.5) * 0.7);
		float grey = dot(colour, vec3(0.3, 0.55, 0.15));
		colour = mix(colour, mix(colour, vec3(grey), 0.35) * 1.18 + 0.05, bleached);
		gloss *= 1.0 - 0.6 * bleached;
	}
	if (wear > 0.0) {
		float field = patches(place * 0.9) * 0.65 + patches(place * 3.7) * 0.35;
		colour = mix(colour, colour * 1.16 + 0.03, 1.0 - COLOR.a);                     // edges are a little paler everywhere
		colour = mix(colour, worn.rgb, smoothstep(0.62, 0.70, field - COLOR.a * 0.5 + (wear - 0.5) * 0.3));   // and here and there worn through
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * rim;
	ALBEDO = mix(colour, colour * 1.5 + 0.22, edge);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = gloss * 0.6;
#ifdef SEE_THROUGH
	ALPHA = there;
#endif
}

void light() {
	DIFFUSE_LIGHT += sunlit(dot(NORMAL, LIGHT), wrap, ALBEDO) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += sheen(NORMAL, LIGHT, VIEW, ROUGHNESS) * SPECULAR_AMOUNT * 0.42 * ATTENUATION * LIGHT_COLOR / PI;
}
