shader_type canvas_item;
// ParallaxTrees: draws a hand-drawn tree's shape (texture alpha) filled with
// the layer colour, optionally blurred, and optionally only over the outside
// scenes' sky.
// - blur: in world units; converted to texture pixels with the sprite's scale.
// - mask_to_sky: a pixel is only drawn where the screen showed the Sky colour
//   (0, 0, 1/255) before the outside lighting pass. The trees are drawn after
//   the lighting (z 101), so lights never touch them, yet every object stays
//   in front. This relies on Godot reusing one screen copy per frame: the
//   Lighting node (z 100) makes the copy, and this shader reads that same copy.

uniform vec4 fill_color : source_color = vec4(0.05, 0.05, 0.07, 1.0);
uniform float blur = 0.0;
uniform bool mask_to_sky = false;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

varying float blur_texels;

void vertex() {
	blur_texels = blur / max(length(MODEL_MATRIX[0].xy), 0.0001);
}

void fragment() {
	if (mask_to_sky) {
		vec3 s = texture(screen_tex, SCREEN_UV).rgb;
		bool sky = max(s.r, s.g) < 0.5 / 255.0 && abs(s.b - 1.0 / 255.0) < 0.5 / 255.0;
		if (!sky) {
			discard;
		}
	}
	float a = texture(TEXTURE, UV).a;
	if (blur_texels > 0.5) {
		// Disc blur: the centre plus three rings of 12 samples.
		vec2 texel = TEXTURE_PIXEL_SIZE * blur_texels;
		float sum = a;
		float weight = 1.0;
		for (int ring = 1; ring <= 3; ring++) {
			float r = float(ring) / 3.0;
			float w = 1.0 - r * 0.5;
			for (int i = 0; i < 12; i++) {
				float ang = (float(i) + 0.5 * float(ring)) / 12.0 * 6.2831853;
				sum += texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * texel * r).a * w;
				weight += w;
			}
		}
		a = sum / weight;
	}
	COLOR = vec4(fill_color.rgb, fill_color.a * a);
}
