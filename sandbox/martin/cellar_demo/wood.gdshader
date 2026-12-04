shader_type spatial;
// Procedural wood for the cellar demo (Martin's sandbox).
// Works on stretched meshes: the pattern is computed in "plank space" (metres,
// grain along the mesh's longest scaled axis), so a unit plank or unit box
// scaled to 4 x 0.05 x 0.25 m gets grain along its 4 m side.
// The style uniforms are set from cellar_demo.gd (WOOD_STYLES); `tint` is per surface.

uniform vec3 light_color : source_color = vec3(0.55, 0.38, 0.22);
uniform vec3 dark_color : source_color = vec3(0.3, 0.19, 0.1);
uniform float tint = 1.0;
uniform float ring_frequency = 8.0;
uniform float ring_distortion = 0.6;
uniform float grain_strength = 0.35;
uniform float plank_variation = 0.3;
uniform float rot_amount = 0.0;
uniform vec3 rot_color : source_color = vec3(0.1, 0.12, 0.06);
uniform float roughness_value = 0.85;
// 0 = the model's own normals, 1 = each face lit as if perfectly flat
// (keeps the jagged shape, removes the light "tiger stripes" from dents).
uniform float normal_flatten : hint_range(0.0, 1.0) = 1.0;

varying vec3 wood_pos;
varying float seed;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	// MODEL_MATRIX includes the MultiMesh instance transform, so this is per plank.
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX * s;
	if (s.y > s.x && s.y >= s.z) {
		p = p.yxz;
	} else if (s.z > s.x && s.z > s.y) {
		p = p.zyx;
	}
	// Flatten normals: snap to the nearest box-face direction, judged in stretched
	// space (local normals scale by 1/s), then convert back to local space.
	vec3 ns = normalize(NORMAL / s);
	vec3 an = abs(ns);
	vec3 flat_n = an.x >= an.y && an.x >= an.z ? vec3(sign(ns.x), 0.0, 0.0)
		: (an.y >= an.z ? vec3(0.0, sign(ns.y), 0.0) : vec3(0.0, 0.0, sign(ns.z)));
	NORMAL = normalize(normalize(mix(ns, flat_n, normal_flatten)) * s);

	seed = hash(floor(MODEL_MATRIX[3].xyz * 7.31) + 0.5);
	wood_pos = p + vec3(seed * 37.0, seed * 11.0 + 2.0, seed * 5.0 + 2.0);
}

void fragment() {
	vec3 p = wood_pos;
	// Growth rings around a virtual log axis running along x, warped by noise.
	float warp = fbm(p * vec3(0.4, 3.0, 3.0)) * ring_distortion;
	float rings = fract((length(p.yz) + warp) * ring_frequency);
	rings = smoothstep(0.0, 0.6, rings) * (1.0 - smoothstep(0.75, 1.0, rings));
	// Fine fibres along the grain.
	float grain = fbm(p * vec3(1.5, 60.0, 60.0));
	float pattern = clamp(rings * 0.7 + (grain - 0.5) * grain_strength * 2.0 + 0.15, 0.0, 1.0);
	vec3 col = mix(dark_color, light_color, pattern);
	col *= 1.0 + (seed - 0.5) * plank_variation;
	// Damp / rot blotches.
	float blotch = smoothstep(0.45, 0.75, fbm(p * 1.3 + 3.0)) * rot_amount;
	col = mix(col, rot_color, blotch);
	ALBEDO = col * tint;
	ROUGHNESS = mix(roughness_value, roughness_value * 0.5, blotch);
}
