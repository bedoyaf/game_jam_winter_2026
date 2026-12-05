shader_type canvas_item;
render_mode unshaded, blend_add;
// Outside night lighting, air pass (z 102, after the parallax trees at 101): adds the lights'
// glow (fog, glow, halo) over the sky only, so it shows in front of the trees. Over plain sky
// the result equals the old single pass. Body shared with outside_lighting.gdshader.
#define AIR_PASS
#include "res://content/shaders/outside_lighting.gdshaderinc"
