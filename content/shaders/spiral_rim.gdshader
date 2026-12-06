shader_type canvas_item;
// The TentacleTarget hover spiral: the black drawing plus a thin pale rim around it,
// so it still reads on the dark night scenes. rim_px is in texture pixels.

uniform vec4 rim_color : source_color = vec4(0.9, 0.85, 0.7, 0.85);
uniform float rim_px = 40.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = TEXTURE_PIXEL_SIZE * rim_px;
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * d).a);
	}
	vec4 rim = vec4(rim_color.rgb, rim_color.a * a);
	vec4 col = mix(rim, vec4(c.rgb, 1.0), c.a);
	col.a = max(c.a, rim.a);
	COLOR = col * vec4(1.0, 1.0, 1.0, COLOR.a);
}
