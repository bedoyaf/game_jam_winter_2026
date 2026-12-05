shader_type canvas_item;
render_mode unshaded;
// Outside night lighting, main pass (z 100): lights the scene. The body is shared with
// outside_lighting_air.gdshader in outside_lighting.gdshaderinc. The sky's glow (fog, halo)
// is left to the air pass, so it can sit in front of the parallax trees drawn in between.
#include "res://content/shaders/outside_lighting.gdshaderinc"
