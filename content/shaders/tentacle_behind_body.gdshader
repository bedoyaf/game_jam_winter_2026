shader_type canvas_item;
// The tentacle's body and tip: hidden where the player's body sprite is opaque, so the tentacle comes
// out from behind the body (it's drawn above the lighting, the player under it). Fed every frame by
// scripts/outside/tentacle/tentacle.gd (its `body` export).

uniform bool enabled = false;
uniform sampler2D body_tex : filter_linear;
// The body sprite's inverse global transform (x axis, y axis, origin): canvas -> sprite local.
uniform vec2 inv_x = vec2(1.0, 0.0);
uniform vec2 inv_y = vec2(0.0, 1.0);
uniform vec2 inv_o = vec2(0.0);
uniform vec2 rect_pos;  // the sprite's drawn rect, in its local space (Sprite2D.get_rect())
uniform vec2 rect_size = vec2(1.0);
uniform bool flip_h = false;

varying vec2 canvas_pos;

void vertex() {
	canvas_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (enabled) {
		vec2 local = inv_x * canvas_pos.x + inv_y * canvas_pos.y + inv_o;
		vec2 uv = (local - rect_pos) / rect_size;
		if (flip_h) {
			uv.x = 1.0 - uv.x;
		}
		if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
			COLOR.a *= 1.0 - smoothstep(0.3, 0.7, texture(body_tex, uv).a);
		}
	}
}
