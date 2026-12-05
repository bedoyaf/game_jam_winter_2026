shader_type canvas_item;
// Martin's handwritten shoggoth lines (cellar demo, sandbox). The texture is
// the ink on a transparent background. This shader softens the ink edges,
// adds a coloured glow and a dark halo so the text stands out on any
// background, and handles the fade/"being written" transition.
// All uniforms are set every frame from cellar_demo.gd ("Handwriting" exports).

uniform float reveal = 1.0;  // 0 hidden .. 1 fully shown
uniform float wipe = 0.6;  // 0 = plain fade, 1 = appears left to right like ink being written
uniform vec3 ink_color : source_color = vec3(0.75, 0.1, 0.08);
uniform float ink_tint = 0.0;  // 0 = your real ink colour, 1 = ink_color
uniform float brightness = 1.3;  // brighter ink reads better in the dark
uniform float edge_soften = 1.0;  // texels of blur on the ink edge (removes jaggies)
uniform vec3 glow_color : source_color = vec3(1.0, 0.3, 0.15);
uniform float glow_strength = 0.8;
uniform float glow_radius = 8.0;  // in texels
uniform float halo = 0.5;  // dark halo behind the text, for contrast on bright areas
uniform float pulse = 0.15;  // slow breathing of the glow

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec4 tex = texture(TEXTURE, UV);

	// Average alpha on rings around UV (cheap blurs): small for the edges,
	// wide for the glow and halo.
	float near = 0.0;
	float wide = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) / 12.0 * 6.2831853;
		vec2 dir = vec2(cos(ang), sin(ang)) * texel;
		near += texture(TEXTURE, UV + dir * edge_soften).a;
		near += texture(TEXTURE, UV + dir * edge_soften * 0.5).a;
		wide += texture(TEXTURE, UV + dir * glow_radius).a;
		wide += texture(TEXTURE, UV + dir * glow_radius * 0.5).a;
	}
	near /= 24.0;
	wide /= 24.0;

	// Softened ink: blend the sharp alpha with the small blur.
	float soft = (tex.a + near * 2.0) / 3.0;
	float ink_a = smoothstep(0.08, 0.75, soft);
	vec3 ink = mix(tex.rgb, ink_color, ink_tint) * brightness;

	// Glow and dark halo from the wide blur.
	float breathe = 1.0 + pulse * sin(TIME * 1.7);
	float glow_a = clamp(wide * 2.5 * glow_strength * breathe, 0.0, 1.0);
	float halo_a = clamp(wide * 3.0 * halo, 0.0, 1.0);

	// Composite (premultiplied): halo, then glow, then ink.
	vec3 rgb = vec3(0.0);
	float a = halo_a;
	rgb = glow_color * glow_a + rgb * (1.0 - glow_a);
	a = glow_a + a * (1.0 - glow_a);
	rgb = ink * ink_a + rgb * (1.0 - ink_a);
	a = ink_a + a * (1.0 - ink_a);

	// Transition: plain fade blended with a ragged left-to-right wipe.
	float edge = 0.12;
	float front = reveal * (1.0 + edge);
	float ragged = (hash(floor(UV * vec2(40.0, 12.0))) - 0.5) * 0.04;
	float wiped = 1.0 - smoothstep(front - edge, front, UV.x + ragged);
	float shown = mix(reveal, wiped * smoothstep(0.0, 0.3, reveal), wipe);

	COLOR = vec4(rgb / max(a, 0.0001), a * shown);  // un-premultiply
}
