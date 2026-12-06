shader_type canvas_item;
// Draws a node only where the outside scenes show the night Sky, so everything in the scene
// (player, houses, lamps, bushes, snow) stays in front of it: for things far in the background,
// e.g. act 3's eyes in the forest. Same sky test as ParallaxTrees' mask_to_sky: put the node at
// z 101 (above the Lighting node), so the screen copy it reads is the scene before lighting.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

void fragment() {
	vec3 s = texture(screen_tex, SCREEN_UV).rgb;
	bool sky = max(s.r, s.g) < 0.5 / 255.0 && abs(s.b - 1.0 / 255.0) < 0.5 / 255.0;
	COLOR = sky ? texture(TEXTURE, UV) * COLOR : vec4(0.0);
}
