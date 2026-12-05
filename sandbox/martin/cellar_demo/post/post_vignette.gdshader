shader_type canvas_item;
// Post pass 4 — vignette, edge blur and haze (cellar demo, Martin's sandbox).
// Darkens and blurs toward the edges (like an old lens or a hazy memory),
// adds a soft glow around bright areas, and a little colour fringing.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.55;  // vignette darkness
uniform float softness = 0.55;  // how far in the vignette reaches
uniform vec3 vignette_color : source_color = vec3(0.0);
uniform float edge_blur = 1.5;  // blur at the edges (mip level)
uniform float haze = 0.2;  // glow around bright areas
uniform float aberration = 0.0015;  // colour fringing at the edges

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 from_center = uv - 0.5;
	float d = length(from_center * vec2(1.0, 0.75)) * 1.6;  // 0 centre .. ~1 corners
	float lod = edge_blur * smoothstep(0.35, 1.0, d);
	vec2 shift = from_center * aberration * d;
	vec3 c = vec3(
		textureLod(screen_texture, uv + shift, lod).r,
		textureLod(screen_texture, uv, lod).g,
		textureLod(screen_texture, uv - shift, lod).b);
	vec3 glow = textureLod(screen_texture, uv, 4.0).rgb;
	c += glow * glow * haze;
	float v = smoothstep(1.0 - softness, 1.15, d) * strength;
	c = mix(c, vignette_color, v);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
