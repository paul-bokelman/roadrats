shader_type spatial;
// What happened to the walls, floors and furniture: stains, runs, cracks, burns... painted on flat patches a hair
// above the surface, all in one mesh. UV -1..1 over the patch, UV2: which kind and its own seed, COLOR.a how strong.
render_mode specular_disabled, depth_draw_never, cull_back;
#include "res://sets/kit/shaders/light.gdshaderinc"
#include "res://sets/kit/shaders/water.gdshaderinc"
varying flat int kind;
varying flat float seed;
varying vec2 metres;
varying vec3 paint;

void vertex() {
	kind = int(UV2.x);
	seed = floor(UV2.y);
	metres = vec2(fract(UV2.x), fract(UV2.y)) * 10.0;  // half its size
	paint = pow(COLOR.rgb, vec3(2.2));
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

void fragment() {
	vec2 p = UV * metres;  // in metres, so soft edges are the same everywhere
	float small = min(metres.x, metres.y);
	float wob = blobs(vec3(p / small * 1.6 + 7.0, seed * 3.3)) - 0.5;
	float wob2 = blobs(vec3(p / small * 3.6 + 3.0, seed * 5.7)) - 0.5;
	float r = length(UV) + wob * 0.75 + wob2 * 0.20;
	float rim = smoothstep(0.80, 1.0, max(abs(UV.x), abs(UV.y)));  // never cut off straight by its own patch
	r = mix(r, max(r, 1.0), rim);
	float a = 0.0;
	vec3 c = paint;
	float soft = 0.012 / small;
	if (kind == 0) {  // dried up: pale inside, a dark rim
		a = (1.0 - smoothstep(0.76 - soft, 0.80 + soft, r)) * 0.55;
		a = max(a, (1.0 - smoothstep(0.0, soft + 0.16, abs(r - 0.70) - 0.02)) * 0.85);
		a = max(a, (1.0 - smoothstep(0.42 - soft, 0.46 + soft, r + wob2 * 0.2)) * 0.78);
	} else if (kind == 1) {  // a blot
		a = 1.0 - smoothstep(0.72 - soft, 0.72 + soft, r);
	} else if (kind == 2) {  // runs down from the top
		float x = p.x / 0.055 + seed;
		float col = floor(x);
		float len = mix(0.25, 1.9, hash(vec3(col, seed, 1.0))) * (1.0 - UV.x * UV.x * 0.7);
		float wide = mix(0.16, 0.42, hash(vec3(col, seed, 2.0)));
		float down = 1.0 - UV.y;
		a = (1.0 - smoothstep(wide, wide + 0.16, abs(fract(x) - 0.5 + wob * 0.2))) * (1.0 - smoothstep(len - 0.05, len, down));
		a = max(a, 1.0 - smoothstep(0.10, 0.16, down + wob * 0.3));
		a *= smoothstep(1.0, 0.86, abs(UV.x));
	} else if (kind == 3) {  // a crack with two branches
		vec2 b = p + vec2(wob2, wob) * small * 0.50;
		float d = seg(b, vec2(-metres.x * 0.9, metres.y * 0.6), vec2(-metres.x * 0.1, metres.y * 0.05));
		d = min(d, seg(b, vec2(-metres.x * 0.1, metres.y * 0.05), vec2(metres.x * 0.9, -metres.y * 0.6)));
		d = min(d, seg(b, vec2(-metres.x * 0.1, metres.y * 0.05), vec2(metres.x * 0.15, metres.y * 0.75)) + 0.003);
		d = min(d, seg(b, vec2(metres.x * 0.35, -metres.y * 0.25), vec2(metres.x * 0.2, -metres.y * 0.85)) + 0.003);
		a = 1.0 - smoothstep(0.005, 0.011, d + length(UV) * 0.005);
	} else if (kind == 4) {  // breathed on: smoke, spray, light
		a = pow(1.0 - smoothstep(0.0, 1.0, length(UV) + wob * 0.25), 1.3);
	} else if (kind == 5) {  // a ring from a wet bottle
		a = (1.0 - smoothstep(0.006, 0.012, abs(length(p) - small * 0.78))) * smoothstep(-0.32, -0.12, wob);
	} else if (kind == 6) {  // plaster gone: a pale broken edge round what's behind it
		r = length(UV * vec2(1.0, 1.1)) + wob * 0.62 + wob2 * 0.22;
		r = mix(r, max(r, 1.0), rim);
		a = 1.0 - smoothstep(0.80 - soft, 0.80 + soft, r);
		c = mix(vec3(0.33, 0.24, 0.17), paint, 1.0 - smoothstep(0.66, 0.66 + soft * 2.0, r + wob2 * 0.12));
		float slat = abs(fract(p.y / 0.075) - 0.5);
		c = mix(c, c * 0.40, smoothstep(0.34, 0.40, slat) * step(r, 0.66));
	} else if (kind == 7) {  // a cigar burn
		float d = length(UV) + wob * 0.2;
		a = (1.0 - smoothstep(0.30, 1.0, d)) * 0.75;
		a = max(a, 1.0 - smoothstep(0.42, 0.50, d));
		c = mix(paint, paint * 0.22, 1.0 - smoothstep(0.42, 0.55, d));
	} else if (kind == 8) {  // creeping up from the bottom edge
		a = 1.0 - smoothstep(0.30, 0.42, UV.y * 0.5 + 0.5 + (blobs(vec3(p.x * 2.2, seed, 0.0)) - 0.5) * 0.9 + wob2 * 0.12);
	} else if (kind == 9) {  // sprayed round something that isn't there any more
		vec2 q = abs(UV) - 0.52;
		float d = max(q.x, q.y);
		a = smoothstep(-0.02, 0.02, d) * (1.0 - smoothstep(0.02, 0.42, d + wob * 0.30));
	} else if (kind == 10) {  // spots that spread: mould
		for (int i = 0; i < 9; i++) {
			vec2 o = vec2(hash(vec3(float(i), seed, 1.0)), hash(vec3(float(i), seed, 2.0))) * 1.5 - 0.75;
			float big = mix(0.07, 0.30, hash(vec3(float(i), seed, 3.0))) * (1.1 - length(o) * 0.6);
			a = max(a, 1.0 - smoothstep(big, big + soft * 1.5, length(UV - o) + wob2 * 0.12));
		}
	} else if (kind == 11) {  // a wipe
		float y = UV.y + UV.x * UV.x * 0.35 + wob * 0.25;
		a = (1.0 - smoothstep(0.35, 0.45, abs(y))) * (1.0 - smoothstep(0.70, 0.90, abs(UV.x) + wob2 * 0.5));
		a *= 0.55 + 0.45 * smoothstep(-0.1, 0.1, sin(y * 14.0) + wob2 * 2.0);
	} else if (kind == 12) {  // two tyres
		a = (1.0 - smoothstep(0.10, 0.14, abs(abs(UV.x) - 0.75) + wob2 * 0.08)) * smoothstep(1.0, 0.5, abs(UV.y) + wob);
	}
	if (kind == 13) {  // rain that stays: damp round it, the water, and a pale line where the two meet
		r = length(UV) + wob * 0.95 + wob2 * 0.34;
		r = mix(r, max(r, 1.0), rim);
		float damp = 1.0 - smoothstep(0.74, 0.90, r + wob2 * 0.10);
		float wet = 1.0 - smoothstep(0.62 - soft, 0.62 + soft, r);
		float dry = smoothstep(0.735, 0.755, blobs(vec3(p * 4.2, seed)) - (1.0 - smoothstep(0.25, 0.6, r)) * 0.25);  // where the ground looks out
		wet *= 1.0 - dry;
		vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec4 w = water(p + seed, eye, TIME);
		float edge = wet * (1.0 - smoothstep(0.0, 0.022 / small + soft, abs(r - 0.60)));
		c = mix(paint, vec3(0.012, 0.014, 0.040), wet);
		EMISSION = w.rgb * w.a * wet + vec3(0.070, 0.080, 0.20) * edge * 0.6;
		a = mix(damp * 0.62, w.a, wet);
		EMISSION *= COLOR.a;
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * COLOR.a;
	ROUGHNESS = 0.95;
}
void light() { DIFFUSE_LIGHT += toon(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION); }
