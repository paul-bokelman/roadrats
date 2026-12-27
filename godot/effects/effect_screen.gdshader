shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Two crisp pictures over each other, never a blur, and a pair of plum eyelids.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 apart = vec2(0.0);     // of the screen: from one picture to the other
uniform float turn = 0.0;           // radians the second is turned
uniform float second = 0.0;         // how strong it is
uniform float hue = 0.0;            // radians round the colour wheel
uniform float tones = 7.0;          // steps between dark and light
uniform float flat_ = 0.0;          // how much of the picture is in those steps; 0: the right colours
uniform float vivid = 1.0;
uniform float swims = 0.0;          // of the screen: how far the picture waves
uniform float wave = 0.0;
uniform float white = 0.0;          // 1: nothing else
uniform float lids = 0.0;           // 0 open, 1 shut
uniform vec3 lid : source_color = vec3(0.16, 0.08, 0.13);
uniform vec3 lash : source_color = vec3(0.09, 0.04, 0.08);

void fragment() {
	vec2 at = SCREEN_UV - 0.5;
	at *= 1.0 - 1.6 * abs(apart.x) - 2.0 * swims;                                // (so neither shows the edge)
	at.x += sin(at.y * 11.0 + wave) * swims;
	at.y += sin(at.x * 8.0 + wave * 0.8) * swims;
	vec3 seen = texture(screen, at + 0.5 - apart * 0.5).rgb;
	vec3 other = texture(screen, at + at.yx * vec2(-turn, turn) + 0.5 + apart * 0.5).rgb;
	seen = mix(seen, other, second);
	if (flat_ > 0.0) {
		float grey = dot(seen, vec3(0.33333));
		seen = seen * cos(hue) + cross(vec3(0.57735), seen) * sin(hue) + vec3(grey) * (1.0 - cos(hue));
		seen = clamp(mix(vec3(grey), seen, vivid), 0.0, 1.0);
		seen = mix(seen, floor(seen * tones + 0.5) / tones, flat_);
	}
	if (lids > 0.0) {
		float x = SCREEN_UV.x * 2.0 - 1.0;
		float bow = 0.16 * x * x * (1.0 - lids);
		float top = lids * 0.68 + bow * step(0.001, lids) - 0.12 * (1.0 - lids);
		float low = lids * 0.36 + bow * 0.6 - 0.2 * (1.0 - lids);
		float over = max(top - SCREEN_UV.y, low - (1.0 - SCREEN_UV.y));
		vec3 skin = mix(lash, lid, smoothstep(0.0, 0.09, over));
		seen = mix(seen, skin, smoothstep(-0.018, 0.012, over));
	}
	COLOR = vec4(mix(seen, vec3(1.0, 0.98, 0.94), white), 1.0);
}
