shader_type canvas_item;
// Draw shader for snow particles: the flake texture tinted by the particle color,
// faded out below the ground line.

uniform float ground_y = 0.0;      // world y of the ground
uniform float ground_fade = 20.0;  // px; 0 = don't stop at the ground

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (ground_fade > 0.0) {
		c.a *= 1.0 - smoothstep(ground_y, ground_y + ground_fade, world_y);
	}
	COLOR = c;
}
