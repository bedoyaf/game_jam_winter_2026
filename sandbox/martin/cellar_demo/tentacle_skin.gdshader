shader_type spatial;
// Tentacle skin for the cellar demo (Martin's sandbox). All uniforms are set
// every frame from cellar_demo.gd ("Tentacle skin" exports), so they can be
// tuned while the game runs.
// UV2 is baked by cellar_demo.gd from the rest pose: x = 0 at the base .. 1 at
// the tip, y = 0..1 around the tentacle. Patterns use it, so they stay glued
// to the skin while the tentacle bends.
// Note: wetness (clearcoat) and backlight may be ignored by the web build's
// Compatibility renderer.

uniform vec3 base_color : source_color = vec3(0.03, 0.04, 0.03);
uniform vec3 tip_color : source_color = vec3(0.12, 0.14, 0.09);
uniform float gradient_power = 1.5;  // >1 keeps the tip colour near the tip
uniform float roughness_value = 0.25;
uniform float specular_value = 0.6;
uniform float metallic_value = 0.0;
uniform float wetness = 0.8;  // clearcoat: a second, sharp, wet highlight
uniform float rim_value = 0.6;
uniform float rim_tint_value = 0.3;
uniform vec3 backlight_color : source_color = vec3(0.05, 0.08, 0.02);  // light shining through thin parts
uniform vec3 pattern_color : source_color = vec3(0.0);
uniform float pattern_strength = 0.2;
uniform float pattern_scale = 6.0;
uniform float pattern_veins = 0.0;  // 0 = blotches, 1 = thin veins
uniform float bump_strength = 0.4;
uniform vec3 glow_color : source_color = vec3(0.2, 1.0, 0.6);
uniform float glow_strength = 0.0;  // the pattern glows (bioluminescence)

varying vec2 skin;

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
	skin = UV2;
}

void fragment() {
	// Seamless coordinates on the tentacle's surface (a cylinder, so no seam around it).
	float around = skin.y * TAU;
	vec3 q = vec3(cos(around), sin(around), skin.x * 7.0) * pattern_scale * 0.25;
	float blot = smoothstep(0.45, 0.7, fbm(q));
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(fbm(q * 1.7 + 5.0) - 0.5));
	float pat = mix(blot, vein, pattern_veins);

	float g = pow(clamp(skin.x, 0.0, 1.0), gradient_power);
	vec3 col = mix(base_color, tip_color, g);
	ALBEDO = mix(col, pattern_color, pat * pattern_strength);
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
	METALLIC = metallic_value;
	CLEARCOAT = wetness;
	CLEARCOAT_ROUGHNESS = 0.08;
	RIM = rim_value;
	RIM_TINT = rim_tint_value;
	BACKLIGHT = backlight_color * (0.3 + 0.7 * g);  // the thin tip lets more light through
	EMISSION = glow_color * glow_strength * pat;

	// Bumps from the same noise (screen-space bump mapping, no normal map needed).
	float h = fbm(q * 2.0) + pat * 0.5;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - bump_strength * 0.05 * grad);
}
