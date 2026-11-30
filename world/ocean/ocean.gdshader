// Stylised, inviting tropical sea: layered rolling swells, turquoise seabed
// caustics, double-band shore foam, Fresnel sky reflections, sun/moon glitter
// path, and seamless horizon blending.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.08, 0.36, 0.68);
uniform vec3 mid_color : source_color = vec3(0.14, 0.62, 0.84);
uniform vec3 shallow_color : source_color = vec3(0.28, 0.90, 0.86);
uniform vec3 foam_color : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 sky_reflect_color : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.36, 0.77, 0.52);
uniform vec3 sun_glint_color : source_color = vec3(1.0, 0.96, 0.82);
uniform float depth_fade = 2.4;
uniform float foam_width = 0.58;
uniform float wave_height = 0.13;
uniform float ocean_size = 1000.0;
uniform float night_amount = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
// Baked by tools/make_textures.gd: two scrolling layers give the open sea
// small ripples, so the sun glitter and sky reflection sparkle and move.
uniform sampler2D ripple_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ripple_strength = 0.42;

varying vec3 v_world;
varying float v_crest;

float wave(vec2 p, float t) {
	float w1 = sin(dot(p, vec2(0.17, 0.09)) + t * 0.95) * 0.48;
	float w2 = sin(dot(p, vec2(-0.11, 0.21)) - t * 0.78) * 0.42;
	float w3 = sin(dot(p, vec2(0.29, -0.24)) + t * 1.45) * 0.24;
	float w4 = sin(dot(p, vec2(-0.37, -0.15)) + t * 1.95) * 0.14;
	return w1 + w2 + w3 + w4;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float caustic(vec2 p, float t) {
	vec2 a = p * 0.65 + vec2(t * 0.26, -t * 0.19);
	vec2 b = p * 0.92 + vec2(-t * 0.21, t * 0.28);
	float c1 = sin(a.x + sin(a.y * 1.3 + t * 0.7)) * cos(a.y + cos(a.x * 1.1 - t * 0.6));
	float c2 = sin(b.x * 1.2 - cos(b.y - t * 0.8)) * cos(b.y * 1.1 + sin(b.x + t * 0.5));
	float v = abs(c1 + c2) * 0.5;
	return smoothstep(0.45, 0.92, v);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Fade wave height cleanly to 0 at the inner grid rim so the skirt meets with zero seam.
	float rim = max(abs(VERTEX.x), abs(VERTEX.z));
	float edge_fade = 1.0 - smoothstep(ocean_size * 0.36, ocean_size * 0.48, rim);
	float amp = wave_height * edge_fade;
	float h = wave(w.xz, TIME) * amp;
	VERTEX.y += h;
	float e = 0.6;
	float hx = wave(w.xz + vec2(e, 0.0), TIME) * amp;
	float hz = wave(w.xz + vec2(0.0, e), TIME) * amp;
	NORMAL = normalize(vec3(h - hx, e, h - hz));
	v_world = w;
	v_crest = smoothstep(0.05, 0.15, h);
}

void fragment() {
	float depth_raw = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth_raw, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	float water_depth = clamp(-view.z - (-VERTEX.z), 0.0, 100.0);
	float cam_dist = -VERTEX.z;

	float shallow = exp(-water_depth / depth_fade);
	float mid_t = exp(-water_depth / (depth_fade * 1.15));
	// Fade out smoothly before IslandTerrain's -7 m seabed rim so there is zero edge step.
	float rim_mask = 1.0 - smoothstep(4.6, 6.4, water_depth);
	shallow *= rim_mask;
	mid_t *= rim_mask;
	vec3 col = mix(deep_color, mid_color, mid_t);
	col = mix(col, shallow_color, shallow * 0.92);

	// Shimmering seabed caustics visible in clear shallow lagoons.
	float caust_mask = shallow * (1.0 - smoothstep(5.5, 9.0, water_depth)) * (1.0 - smoothstep(35.0, 95.0, cam_dist));
	float caust = caustic(v_world.xz, TIME) * caust_mask * (1.0 - night_amount * 0.65);
	col += vec3(0.28, 0.42, 0.36) * caust * 0.55;

	// Double-band shoreline foam: lapping rim + receding pulse ripple.
	float wob = sin(v_world.x * 1.6 + TIME * 1.4) * 0.13 + sin(v_world.z * 2.1 - TIME * 1.1) * 0.11;
	float shore_foam = 1.0 - smoothstep(foam_width * 0.42, foam_width + wob, water_depth);
	float ripple_band = sin(water_depth * 5.2 - TIME * 2.3 + wob * 3.0);
	float second_foam = smoothstep(0.68, 0.95, ripple_band) * (1.0 - smoothstep(0.35, 1.85, water_depth)) * (1.0 - shore_foam);
	float foam = clamp(shore_foam * 0.88 + second_foam * 0.45, 0.0, 1.0);

	// Subtle wave crest foam on open swells near the camera.
	float crest_foam = v_crest * 0.16 * (1.0 - shallow) * (1.0 - smoothstep(30.0, 140.0, cam_dist));

	// Small moving ripples on top of the swells (fade out toward the horizon).
	vec2 uv1 = v_world.xz * 0.045 + vec2(TIME * 0.021, TIME * 0.013);
	vec2 uv2 = v_world.xz * 0.115 + vec2(-TIME * 0.029, TIME * 0.023);
	vec2 rip = (texture(ripple_tex, uv1).rg * 2.0 - 1.0) + (texture(ripple_tex, uv2).rg * 2.0 - 1.0) * 0.6;
	float rip_k = ripple_strength * (1.0 - smoothstep(70.0, 320.0, cam_dist)) * mix(1.0, 0.45, shallow) * (1.0 - foam * 0.8);
	vec3 n_view = normalize(normalize(NORMAL) + (VIEW_MATRIX * vec4(rip.x * rip_k, 0.0, rip.y * rip_k, 0.0)).xyz);
	// Ripple troughs a touch deeper, crests a touch lighter.
	col *= 1.0 + (rip.x + rip.y) * 0.035 * (1.0 - smoothstep(40.0, 200.0, cam_dist));

	// Fresnel sky reflection gives grazing water glassy depth.
	float ndv = clamp(dot(n_view, normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.5);
	col = mix(col, sky_reflect_color, fresnel * 0.42 * (1.0 - foam * 0.7));

	// Shimmering sun / moon glitter path across the rippled normals.
	vec3 sdir_view = normalize((VIEW_MATRIX * vec4(normalize(sun_dir), 0.0)).xyz);
	vec3 hvec = normalize(sdir_view + normalize(VIEW));
	float spec = pow(clamp(dot(n_view, hvec), 0.0, 1.0), 110.0);
	float glint_fade = 1.0 - smoothstep(180.0, 520.0, cam_dist);
	col += sun_glint_color * spec * mix(1.1, 0.7, night_amount) * glint_fade;

	// Soft nearby water twinkles.
	vec2 cell = floor(v_world.xz * 0.55);
	vec2 inner = fract(v_world.xz * 0.55) - 0.5;
	float blink = hash(cell + floor(TIME * 0.9 + hash(cell) * 5.0));
	float spark = step(0.992, blink) * (1.0 - smoothstep(0.06, 0.28, length(inner)));
	spark *= (1.0 - smoothstep(22.0, 68.0, cam_dist)) * (1.0 - shallow);

	col = mix(col, foam_color, clamp(foam + crest_foam + spark * 0.65, 0.0, 1.0));

	ALBEDO = col;
	NORMAL = n_view;
	ROUGHNESS = mix(0.14, 0.45, foam);
	SPECULAR = 0.62;
	RIM = 0.18;
	ALPHA = clamp(mix(0.60, 0.96, 1.0 - shallow) + foam * 0.32, 0.0, 1.0);
}
