shader_type spatial;
// Candle flame for the cellar demo (Martin's sandbox): the flat flame quad from
// candle.glb, turned to face the camera around the vertical axis (like Unity's
// held candle, but seen from any side), with a soft additive glow.
// `level` 0..1 is driven per candle from cellar_demo.gd (flicker, wind, relight);
// `lean` bends the top sideways when the wind hits it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 flame_color : source_color = vec3(1.0, 0.55, 0.18);
uniform float energy = 3.0;
uniform float level = 1.0;
uniform float lean = 0.0;
uniform float seed = 0.0;

void vertex() {
	float up = 1.0 - UV.y;  // 0 at the bottom of the quad, 1 at the tip
	float half_w = abs(VERTEX.x);
	float sway = sin(TIME * 9.0 + seed) * 0.5 + sin(TIME * 23.0 + seed * 3.0) * 0.25;
	VERTEX.x += half_w * 2.0 * (sway * 0.12 + lean) * up * up;

	// Billboard around Y, keeping the node's scale (same as BILLBOARD_FIXED_Y).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 t = texture(flame_tex, UV);
	float core = smoothstep(0.55, 1.0, t.a);  // white-hot middle
	vec3 col = mix(flame_color, vec3(1.0, 0.93, 0.75), core);
	ALBEDO = col * energy;
	ALPHA = t.a * clamp(level, 0.0, 1.0);
}
