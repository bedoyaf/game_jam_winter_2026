shader_type canvas_item;
// Post pass 2 — silhouettes and fog (cellar demo, Martin's sandbox).
// Pushes the image toward the town's style (dark silhouettes against light and
// fog): everything below `black_point` becomes solid black, mid-tones get an
// S-curve, and bright areas wash out into a flat fog colour.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float black_point = 0.06;
uniform float white_point = 0.9;
uniform float monochrome = 0.0;  // 0 = keep colour, 1 = greyscale
uniform vec3 fog_color : source_color = vec3(0.7, 0.74, 0.78);
uniform float fog_amount = 0.25;  // how much the bright areas turn into fog

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float t = clamp((l - black_point) / max(white_point - black_point, 0.001), 0.0, 1.0);
	t = t * t * (3.0 - 2.0 * t);  // S-curve
	vec3 col = c * (t / max(l, 0.001));  // keep the hue, use the new brightness
	col = mix(col, vec3(t), monochrome);
	col = mix(col, fog_color * (0.6 + 0.4 * t), fog_amount * smoothstep(0.35, 1.0, t));
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
