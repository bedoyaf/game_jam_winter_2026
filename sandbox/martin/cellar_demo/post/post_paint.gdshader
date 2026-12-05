shader_type canvas_item;
// Post pass 3 — posterize + ink outlines (cellar demo, Martin's sandbox).
// Fewer colour steps with ordered (Bayer) dithering, and dark outlines where
// the brightness changes sharply, for a drawn rather than rendered look.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float levels = 8.0;  // colour steps per channel
uniform float dither = 0.5;  // 0 = hard bands, 1 = fully dithered
uniform float ink = 0.6;  // outline strength
uniform float ink_threshold = 0.2;  // lower = more outlines
uniform float ink_width = 1.0;  // in pixels
uniform vec3 ink_color : source_color = vec3(0.0);

const float BAYER[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

float lum(vec2 uv) {
	return dot(texture(screen_texture, uv).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;

	ivec2 p = ivec2(mod(FRAGCOORD.xy, 4.0));
	float b = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
	float steps = max(levels - 1.0, 1.0);
	c = floor(c * steps + 0.5 + b * dither) / steps;

	// Sobel edge detection on brightness.
	vec2 o = SCREEN_PIXEL_SIZE * ink_width;
	float tl = lum(SCREEN_UV + vec2(-o.x, -o.y));
	float tc = lum(SCREEN_UV + vec2(0.0, -o.y));
	float tr = lum(SCREEN_UV + vec2(o.x, -o.y));
	float ml = lum(SCREEN_UV + vec2(-o.x, 0.0));
	float mr = lum(SCREEN_UV + vec2(o.x, 0.0));
	float bl = lum(SCREEN_UV + vec2(-o.x, o.y));
	float bc = lum(SCREEN_UV + vec2(0.0, o.y));
	float br = lum(SCREEN_UV + vec2(o.x, o.y));
	float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
	float gy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr);
	float edge = smoothstep(ink_threshold, ink_threshold + 0.1, length(vec2(gx, gy)));
	c = mix(c, ink_color, edge * ink);

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
