shader_type canvas_item;
// Post pass 5 — film grain, flicker, scratches and dust (cellar demo, Martin's
// sandbox). Grain is stronger in dark areas (like real film) and changes at
// `fps`, not every frame, which reads as film rather than video noise.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float amount = 0.1;
uniform float size = 1.5;  // grain size in pixels
uniform float fps = 24.0;  // how often the grain pattern changes
uniform float shadow_bias = 0.6;  // 0 = even, 1 = grain mostly in the darks
uniform float color_grain = 0.0;  // 0 = grey grain, 1 = coloured grain
uniform float flicker = 0.03;  // whole-frame brightness wobble
uniform float scratches = 0.0;  // thin vertical lines
uniform float dust = 0.0;  // dark specks

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float frame = floor(TIME * fps);
	vec2 cell = floor(FRAGCOORD.xy / max(size, 1.0));
	float l = dot(c, vec3(0.299, 0.587, 0.114));

	float n = hash(vec3(cell, frame)) - 0.5;
	vec3 grain = vec3(n);
	vec3 coloured = vec3(n, hash(vec3(cell, frame + 17.0)) - 0.5, hash(vec3(cell, frame + 43.0)) - 0.5);
	grain = mix(grain, coloured, color_grain);
	float weight = mix(1.0, 1.6 * (1.0 - l), shadow_bias);
	c += grain * amount * weight;

	c *= 1.0 + (hash(vec3(frame, 1.0, 7.0)) - 0.5) * 2.0 * flicker;

	// Scratches: a few thin columns per frame, brighter or darker.
	float col = floor(SCREEN_UV.x * 900.0);
	float s = step(1.0 - scratches * 0.004, hash(vec3(col, frame, 3.0)));
	c = mix(c, c * (hash(vec3(col, frame, 5.0)) > 0.5 ? 1.6 : 0.4), s * 0.6);

	// Dust: rare dark specks a few pixels wide.
	vec2 speck = floor(FRAGCOORD.xy / 3.0);
	float d = step(1.0 - dust * 0.0015, hash(vec3(speck, frame + 91.0)));
	c = mix(c, vec3(0.02), d * 0.8);

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
