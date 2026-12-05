// Full-screen night lighting for the outside scene, output in gray tones.
// The scene is drawn unlit (full brightness); this pass multiplies it by light.
// Lights are LightSource nodes; their settings arrive per light from outside_lighting.gd.
// Shadows are ray-marched through the 2D SDF built from LightOccluder2D nodes,
// so penumbras widen with distance from the occluder (contact hardening).
// The exact color (0, 0, 1/255) is treated as sky (the scene has a Sky rect of that color at
// the back). It looks black, but pure black art (silhouettes) is not mistaken for sky.

#define MAX_LIGHTS 16    // must match MAX_LIGHTS in outside_lighting.gd
// Max march steps per pixel per light. Lower = faster, but long shadows may leak light.
#define SHADOW_STEPS 40

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

group_uniforms ambient;
uniform float ambient = 0.07;                // base light everywhere
uniform float sky_top = 0.01;
uniform float sky_horizon = 0.06;
uniform float exposure = 1.4;

group_uniforms ground;
uniform float ground_depth_falloff = 448.0;  // world units; light fades this fast below the ground surface

// set by outside_lighting.gd
uniform int light_count = 0;
uniform vec4 light_a[MAX_LIGHTS];   // screen uv xy, aim direction xy
uniform vec4 light_b[MAX_LIGHTS];   // energy, range, falloff radius, shadow sharpness (0 = no shadows)
uniform vec4 light_c[MAX_LIGHTS];   // cos inner angle, cos outer angle, leak, fog
uniform vec4 light_d[MAX_LIGHTS];   // glow, glow size, halo, halo size
uniform vec4 light_e[MAX_LIGHTS];   // color rgb, unused
uniform float ground_uv_y = 1.0;
uniform float px_per_unit = 1.0;   // screen px per world unit

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Per-pixel noise in 0..1 that is stable over time (interleaved gradient noise).
float ign(vec2 frag) {
	return fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
}

float tonemap(float x) {  // ACES fit
	return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void fragment() {
	vec3 scene = texture(screen_tex, SCREEN_UV).rgb;
	bool sky = max(scene.r, scene.g) < 0.5 / 255.0 && abs(scene.b - 1.0 / 255.0) < 0.5 / 255.0;
#ifdef AIR_PASS
	if (!sky) {
		discard;  // the main pass already added the air everywhere but the sky
	}
	bool run_lights = true;
#else
	// The sky ignores the lights in this pass (the air pass adds its glow), so skip the loop there.
	// (No early `return`: Godot doesn't allow it in fragment().)
	bool run_lights = !sky;
#endif
	float albedo = dot(scene, vec3(0.299, 0.587, 0.114));
	vec2 p = screen_uv_to_sdf(SCREEN_UV);
	bool solid = texture_sdf(p) <= 0.0;      // inside an occluder: lit, but casts no self shadow
	float ground_y = screen_uv_to_sdf(vec2(0.5, ground_uv_y)).y;
	float depth = max(p.y - ground_y, 0.0);
	float surface = exp(-depth / ground_depth_falloff);
	float above = p.y < ground_y ? 1.0 : surface;
	float jitter = ign(FRAGCOORD.xy);

	// The world is gray (albedo); only the light carries color.
	vec3 light = vec3(ambient * mix(0.5, 1.0, surface));
	vec3 air = vec3(0.0);

	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count || !run_lights) break;
		vec4 la = light_a[i];
		vec4 lb = light_b[i];
		vec4 lc = light_c[i];
		vec4 ld = light_d[i];

		vec2 lp = screen_uv_to_sdf(la.xy);
		vec2 to_p = p - lp;
		float d = length(to_p);
		vec2 dir = to_p / max(d, 0.001);

		float cone = smoothstep(lc.y, lc.x, dot(dir, la.zw));
		cone = mix(lc.z, 1.0, cone * cone);
		float win = clamp(1.0 - pow(d / lb.y, 4.0), 0.0, 1.0);
		float atten = win * win / (1.0 + d * d / (lb.z * lb.z));
		float l = lb.x * atten * cone;

		// Soft shadow: march from the pixel toward the light through the SDF.
		// Inlined on purpose: the Compatibility (web) renderer fails to compile
		// texture_sdf() inside a user function. Skipped where the light can't matter.
		float visible = l * max(sky ? 0.0 : surface, lc.w * above);
		if (lb.w > 0.0 && visible > 0.002 && !solid) {
			vec2 rd = -dir;
			// SDF coordinates are world units; step sizes are kept relative to screen pixels.
			float u = 1.6 / px_per_unit;
			float maxt = d - 4.0 * u;
			float res = 1.0;
			float t = 1.5 * u;
			float ph = 1e10;  // previous step's distance
			for (int s = 0; s < SHADOW_STEPS; s++) {
				if (t >= maxt) break;
				float h = texture_sdf(p + rd * t);
				if (h < 0.25 * u) { res = 0.0; break; }
				// Penumbra = closest miss relative to distance travelled. Estimate the closest
				// point between this step and the last (not just at the samples) to avoid
				// banding; only valid while h < 2 * ph, otherwise use the sample itself.
				float y = h < 2.0 * ph ? h * h / (2.0 * ph) : 0.0;
				float closest = sqrt(max(h * h - y * y, 0.0));
				res = min(res, lb.w * closest / max(t - y, 0.001));
				ph = h;
				// Per-pixel random step length: leftover banding becomes fine noise.
				t += clamp(h, 1.5 * u, 60.0 * u) * (0.7 + 0.3 * jitter);  // never longer than h
			}
			res = clamp(res, 0.0, 1.0);
			l *= res * res * (3.0 - 2.0 * res);
		}

		vec3 col = light_e[i].rgb;
		if (!sky) {
			light += col * l * surface;
		}
		air += col * (l * lc.w
				+ ld.x * exp(-d * d / (2.0 * ld.y * ld.y))
				+ ld.z * exp(-d / ld.w)) * above;
	}

	vec3 v;
	if (sky) {
		v = vec3(mix(sky_horizon, sky_top, pow(1.0 - SCREEN_UV.y, 1.5)));
	} else {
		v = albedo * light + air;
	}

#ifdef AIR_PASS
	// Added on top (blend_add): exactly what the air adds to the tonemapped sky, so plain sky
	// ends up as before and anything drawn over the sky in between (trees) gets the glow too.
	vec3 with_air = v + air;
	vec3 lit = vec3(tonemap(with_air.r * exposure), tonemap(with_air.g * exposure), tonemap(with_air.b * exposure));
	vec3 base = vec3(tonemap(v.r * exposure), tonemap(v.g * exposure), tonemap(v.b * exposure));
	COLOR = vec4(max(lit - base, vec3(0.0)), 1.0);
#else
	// Sky pixels get no air here: the air pass adds it after the parallax trees.
	v = vec3(tonemap(v.r * exposure), tonemap(v.g * exposure), tonemap(v.b * exposure));
	v += (hash(SCREEN_UV * 731.0 + fract(TIME)) - 0.5) / 255.0;  // dither out banding
	COLOR = vec4(v, 1.0);
#endif
}
