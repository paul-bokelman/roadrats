shader_type spatial;
// Everything solid that is drawn with SetKit. One material: colour per vertex, and in its alpha what it's made of
// (SetKit.PLAIN, WOOD...) and how worn its edges are. Two or three flat tones with soft edges; nothing finer than a fingertip.
//   UV: metres from the middle of the face, UV2: half its size (y below zero: lying flat)
render_mode specular_disabled;
#include "res://sets/kit/shaders/light.gdshaderinc"
varying vec3 at;
varying vec3 paint;
varying vec3 way;
varying flat int kind;
varying flat float wear;

void vertex() {
	at = VERTEX;
	way = NORMAL;
	paint = pow(COLOR.rgb, vec3(2.2));
	int k = int(round(COLOR.a * 255.0));
	kind = k / 16;
	wear = float(k % 16) / 15.0;
}
float line(float x, float half_wide) { float f = abs(fract(x + 0.5) - 0.5); float px = fwidth(x) + 0.004; return 1.0 - smoothstep(half_wide, half_wide + px, f); }

void fragment() {
	vec3 c = paint;
	vec3 plum = c * vec3(0.70, 0.60, 0.70);
	float big = blobs(at * 1.7 + float(kind) * 3.7);
	float mid = blobs(at * 5.0 + 11.0);
	c = mix(c, plum, smoothstep(0.50, 0.62, big) * 0.30);
	c = mix(c, c * 1.16, smoothstep(0.40, 0.28, big) * 0.6);
	if (kind == 1) {  // wood: a few broad strokes along it
		vec2 g = UV2.x > abs(UV2.y) ? UV : UV.yx;
		vec3 plank = floor(at * 0.9);
		if (min(UV2.x, abs(UV2.y)) < 0.4) {  // one board is one piece of wood from end to end; only wide faces are many
			if (UV2.x > abs(UV2.y)) { if (abs(way.x) > 0.5) plank.z = 0.0; else plank.x = 0.0; }
			else if (UV2.y > 0.0) plank.y = 0.0; else plank.z = 0.0;
		}
		float s = blobs(vec3(g.x * 1.6, g.y * 26.0, dot(plank, vec3(3.1))));
		c = mix(c, plum, smoothstep(0.55, 0.68, s) * 0.55);
		c = mix(c, c * 1.18, smoothstep(0.34, 0.24, s) * 0.6);
	} else if (kind == 2) {  // the wallpaper: wide stripes, a printed club suit on every other one, brown from smoke at the top
		float u = (abs(way.x) > 0.5 ? at.z : at.x) / 0.44;
		float s = abs(fract(u) - 0.5);
		float edge = 0.25 + (mid - 0.5) * 0.02;
		c = mix(c, paint * vec3(0.80, 0.70, 0.62), smoothstep(edge - 0.012, edge + 0.012, s));
		c = mix(c, paint * vec3(0.58, 0.44, 0.44), 1.0 - smoothstep(0.016, 0.03, abs(s - 0.25)));
		vec2 q = vec2((fract(u) - 0.5) * 0.44, (fract(at.y / 0.40 + floor(u) * 0.5) - 0.5) * 0.40);
		float d = min(length(q - vec2(0.0, 0.034)) - 0.027, length(vec2(abs(q.x) - 0.032, q.y + 0.010)) - 0.027);
		d = min(d, max(abs(q.x) - 0.007 - max(-q.y - 0.02, 0.0) * 0.22, abs(q.y + 0.034) - 0.036));
		c = mix(c, paint * vec3(0.66, 0.50, 0.46), (1.0 - smoothstep(0.0, 0.006, d)) * (0.45 + 0.45 * smoothstep(0.62, 0.45, big)));
		c = mix(c, c * vec3(0.74, 0.56, 0.42), smoothstep(1.35, 2.45, at.y + (big - 0.5) * 0.9) * 0.95);
	} else if (kind == 3) {  // carpet: flattened where they walk
		c = mix(c, plum, smoothstep(0.54, 0.60, mid) * 0.26);
		float path = blobs(vec3(at.x * 0.8, 0.0, at.z * 0.8) + 5.0);
		c = mix(c, c * vec3(1.20, 1.14, 1.08) + 0.012, smoothstep(0.52, 0.64, path) * 0.7);
	} else if (kind == 4) {  // lino squares
		vec2 q = at.xz / 0.36;
		float odd = mod(floor(q.x) + floor(q.y), 2.0);
		vec2 f = abs(fract(q) - 0.5);
		c = mix(c, paint * vec3(0.42, 0.58, 0.60), odd);
		c = mix(c, c * 0.80, smoothstep(0.55, 0.64, hash(vec3(floor(q), 2.0))) * 0.7);
		c = mix(c, paint * 0.30, smoothstep(0.476, 0.488, max(f.x, f.y)));
		c = mix(c, c * vec3(0.72, 0.62, 0.58), smoothstep(0.50, 0.58, mid) * 0.6);
	} else if (kind == 5) {  // concrete
		c = mix(c, plum, smoothstep(0.55, 0.60, mid) * 0.35);
		vec2 q = at.xz / 1.9 + (big - 0.5) * 0.03;
		if (UV2.y < 0.0) c = mix(c, plum * 0.78, max(line(q.x, 0.006), line(q.y, 0.006)));
	} else if (kind == 6) {  // tiles
		vec2 q = vec2(abs(way.x) > 0.5 ? at.z : at.x, at.y) / 0.17;
		vec2 f = abs(fract(q) - 0.5);
		c = mix(c, c * vec3(0.82, 0.78, 0.74), smoothstep(0.6, 0.7, hash(vec3(floor(q), 4.0))));
		c = mix(c, paint * vec3(0.45, 0.36, 0.34), smoothstep(0.445, 0.47, max(f.x, f.y)));
	} else if (kind == 7) {  // cinder blocks under old paint
		float row = floor(at.y / 0.24);
		vec2 q = vec2((abs(way.x) > 0.5 ? at.z : at.x) / 0.50 + row * 0.5, at.y / 0.24);
		vec2 f = abs(fract(q) - 0.5);
		float e = max((f.x - 0.5) * 0.50, (f.y - 0.5) * 0.24) + (mid - 0.5) * 0.008;
		c = mix(c, c * 0.84, smoothstep(0.6, 0.72, hash(vec3(floor(q), 9.0))) * 0.8);
		c = mix(c, plum * 0.62, smoothstep(-0.018, -0.010, e));
	} else if (kind == 8) {  // cord: soft ribs
		c = mix(c, plum, (0.5 + 0.5 * sin(UV.x * 6.2832 / 0.055)) * 0.40);
	} else if (kind == 9) {  // check
		vec2 q = UV / 0.15;
		c = mix(c, plum * 0.72, line(q.x, 0.20) * 0.6);
		c = mix(c, plum * 0.72, line(q.y, 0.20) * 0.6);
		c = mix(c, vec3(0.70, 0.46, 0.16), max(line(q.x + 0.5, 0.045), line(q.y + 0.5, 0.045)) * 0.7);
	} else if (kind == 10) {  // brick: fat ones, a few odd, and bare patches where the joints went
		float row = floor(at.y / 0.115);
		vec2 q = vec2((abs(way.x) > 0.5 ? at.z : at.x) / 0.30 + row * 0.5, at.y / 0.115);
		vec2 f = abs(fract(q) - 0.5);
		float odd = hash(vec3(floor(q), 6.0));
		c = mix(c, c * vec3(0.76, 0.68, 0.72), smoothstep(0.66, 0.74, odd));
		c = mix(c, c * vec3(1.22, 1.12, 1.0), smoothstep(0.20, 0.14, odd));
		float e = max((f.x - 0.5) * 0.30, (f.y - 0.5) * 0.115) + (mid - 0.5) * 0.006;
		float far = clamp(fwidth(q.y) * 1.6, 0.0, 1.0);
		c = mix(c, plum * 0.72, smoothstep(-0.012, -0.006, e) * (1.0 - far) * (1.0 - 0.7 * smoothstep(0.56, 0.66, big)));
	} else if (kind == 11) {  // corrugated sheet: ribs up a wall, along z on a roof; a sheet's edge now and then, rust from its foot
		float u = abs(way.x) > 0.5 ? at.z : at.x;
		float far = clamp(fwidth(u) / 0.10, 0.0, 1.0);
		float r = 0.5 + 0.5 * sin(u * 6.2832 / 0.19);
		c = mix(c, mix(plum * 0.80, c * 1.14, smoothstep(0.30, 0.62, r)), (1.0 - far) * 0.75);
		float sheet = floor(u / 1.14);
		c = mix(c, c * 0.86, step(0.62, hash(vec3(sheet, 3.0, 8.0))) * 0.8);
		c = mix(c, plum * 0.6, line(u / 1.14, 0.012) * (1.0 - far));
		float rust = blobs(vec3(u * 3.1, at.y * 0.9, 4.0)) + smoothstep(0.5, 0.0, (UV.y + UV2.y)) * 0.22;
		c = mix(c, vec3(0.20, 0.075, 0.045), smoothstep(0.66, 0.70, rust) * 0.75 * wear);
	}
	if (wear > 0.0) {
		float rub = blobs(at * 9.0);
		float d = min(UV2.x - abs(UV.x), abs(UV2.y) - abs(UV.y));
		c = mix(c, c * 1.35 + vec3(0.030, 0.024, 0.016), (1.0 - smoothstep(0.004, 0.012, d - (rub - 0.42) * 0.045)) * wear * 0.85);  // corners rubbed pale
		if (UV2.y > 0.0) {  // muck climbs up from below
			float h = (UV.y + UV2.y) / max(2.0 * UV2.y, 0.01);
			c = mix(c, c * vec3(0.62, 0.50, 0.52), (1.0 - smoothstep(0.10, 0.17, h + (rub - 0.5) * 0.34)) * 0.45 * wear);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	EMISSION = c * f * 0.10 * (0.35 + 0.65 * clamp(dot(NORMAL, up) * 0.5 + 0.5, 0.0, 1.0));
}
void light() { DIFFUSE_LIGHT += toon(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION); }
