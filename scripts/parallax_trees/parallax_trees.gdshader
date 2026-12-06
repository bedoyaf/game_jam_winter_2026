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

// Cheap blur tuning: mip patch width and ring, as fractions of the blur radius.
const float BOX = 0.45;
const float RING_R = 0.62;  // ring radius
const float RING_W = 0.8;  // ring weight (centre = 1)
// Sample directions of the ring (unit circle).
const vec2 RING_1[8] = vec2[8](vec2(0.9239, 0.3827), vec2(0.3827, 0.9239), vec2(-0.3827, 0.9239), vec2(-0.9239, 0.3827), vec2(-0.9239, -0.3827), vec2(-0.3827, -0.9239), vec2(0.3827, -0.9239), vec2(0.9239, -0.3827));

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
	float a;
	if (blur_texels > 0.5) {
		// Disc blur: the centre plus a ring of 8 samples, each read from the
		// mipmap whose texels are about as wide as the gap between samples, so
		// every read already averages its patch (parallax_trees.gd builds the
		// mipmaps). 9 reads that look like the old 37-read disc, at far less cost.
		vec2 texel = TEXTURE_PIXEL_SIZE * blur_texels;
		float lod = log2(max(blur_texels * BOX, 1.0));
		float sum = textureLod(TEXTURE, UV, lod).a;
		vec2 o1 = texel * RING_R;
		float s1 = 0.0;
		for (int i = 0; i < 8; i++) {
			s1 += textureLod(TEXTURE, UV + RING_1[i] * o1, lod).a;
		}
		a = (sum + s1 * RING_W) / (1.0 + 8.0 * RING_W);
	} else {
		a = texture(TEXTURE, UV).a;
	}
	COLOR = vec4(fill_color.rgb, fill_color.a * a);
}
