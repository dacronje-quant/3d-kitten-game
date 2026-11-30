// Stylised, completely safe-looking sea: soft swells, a bright shallow rim,
// foam where the water meets the sand, and sparkles in the distance.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.12, 0.42, 0.72);
uniform vec3 shallow_color : source_color = vec3(0.3, 0.86, 0.86);
uniform vec3 foam_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float depth_fade = 4.0;
uniform float foam_width = 0.55;
uniform float wave_height = 0.12;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 v_world;

float wave(vec2 p, float t) {
	return sin(p.x * 0.18 + t * 0.9) * 0.6
		+ sin(p.y * 0.23 - t * 0.7) * 0.5
		+ sin((p.x + p.y) * 0.41 + t * 1.6) * 0.25;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = wave(w.xz, TIME) * wave_height;
	VERTEX.y += h;
	float e = 0.5;
	float hx = wave(w.xz + vec2(e, 0.0), TIME) * wave_height;
	float hz = wave(w.xz + vec2(0.0, e), TIME) * wave_height;
	NORMAL = normalize(vec3(h - hx, e, h - hz));
	v_world = w;
}

void fragment() {
	float depth_raw = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth_raw, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	float water_depth = clamp(-view.z - (-VERTEX.z), 0.0, 100.0);

	float shallow = exp(-water_depth / depth_fade);
	vec3 col = mix(deep_color, shallow_color, shallow);

	// Foam: a wobbly band right at the shore line.
	float wob = sin(v_world.x * 1.7 + TIME * 1.3) * 0.12 + sin(v_world.z * 2.3 - TIME) * 0.1;
	float foam = 1.0 - smoothstep(foam_width * 0.5, foam_width + wob, water_depth);
	foam *= 0.85;
	// A few soft glints that twinkle near the camera and fade with distance.
	vec2 cell = floor(v_world.xz * 0.5);
	vec2 inner = fract(v_world.xz * 0.5) - 0.5;
	float blink = hash(cell + floor(TIME * 0.8 + hash(cell) * 4.0));
	float spark = step(0.993, blink) * (1.0 - smoothstep(0.08, 0.3, length(inner)));
	spark *= 1.0 - smoothstep(25.0, 70.0, -VERTEX.z);
	col = mix(col, foam_color, max(foam, spark * 0.7 * (1.0 - shallow)));

	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.55;
	RIM = 0.2;
	ALPHA = mix(0.62, 0.95, 1.0 - shallow) + foam * 0.3;
	ALPHA = clamp(ALPHA, 0.0, 1.0);
}
