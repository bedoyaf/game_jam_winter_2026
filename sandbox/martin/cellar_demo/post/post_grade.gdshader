shader_type canvas_item;
// Post pass 1 — cold, muted colour grade (cellar demo, Martin's sandbox).
// Desaturates, shifts the white balance cold, tints shadows and highlights
// separately (split toning), adds contrast and lifts the blacks (faded print).

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float saturation = 0.45;  // 0 = grey, 1 = unchanged
uniform float temperature = -0.4;  // -1 cold .. 1 warm
uniform vec3 shadow_tint : source_color = vec3(0.35, 0.45, 0.6);
uniform vec3 highlight_tint : source_color = vec3(0.85, 0.92, 1.0);
uniform float tint_strength = 0.35;
uniform float contrast = 1.1;
uniform float lift = 0.03;  // raises pure black, like faded film

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c *= vec3(1.0 + 0.15 * temperature, 1.0, 1.0 - 0.15 * temperature);
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.0, 0.8, l));
	c = mix(c, c * tint / max(dot(tint, vec3(0.3333)), 0.01), tint_strength);
	c = (c - 0.5) * contrast + 0.5;
	c = c * (1.0 - lift) + lift;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
