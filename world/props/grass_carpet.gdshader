// The lawn round the kitten (see grass_carpet.gd). Every tuft works out by itself where it
// grows: its place in a square tile, moved to the copy of that tile nearest to `centre`. The
// ground tells it how high it stands and what colour its roots are, so the lawn melts into
// the painted ground, and it gets shorter towards the edge of the carpet instead of stopping.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D heights : filter_nearest, repeat_disable;          // at the corners of the ground's mesh
uniform sampler2D lawn : filter_linear, repeat_disable;              // the ground's colour; a = how grassy
uniform sampler2D free_spots : filter_linear, repeat_disable;        // 1 = nothing stands here
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float extent = 60.0;       // the ground goes from -extent to extent
uniform float tile = 26.0;
uniform vec2 centre = vec2(0.0);
uniform float tall = 0.27;
uniform float night_amount = 0.0;
global uniform vec3 light_dir;     // towards the sun or moon, and its colour (see DayNight)
global uniform vec3 light_tint;
uniform vec4 paws[4];              // where she is and just was (in the ground's space); w = how much
uniform vec4 ripple = vec4(0.0);   // a ring running outwards: middle (xy), radius, strength

varying vec3 v_col;
varying float v_up;
varying float v_thru;              // how much sun shines through the blade towards the camera

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec4 rnd = INSTANCE_CUSTOM;
	vec2 p = rnd.xy * tile;
	p += tile * floor((centre - p) / tile + 0.5);
	float away = length(p - centre) / (tile * 0.5);
	vec2 at = (p + extent) / (2.0 * extent);
	int n = textureSize(heights, 0).x - 1;
	vec4 ground = textureLod(lawn, (at * float(n) + 0.5) / float(n + 1), 0.0);
	// Thinner further off, and shorter towards the edge.
	float thin = mix(1.1, 0.5, smoothstep(0.35, 1.0, away));
	float grow = smoothstep(0.55, 0.95, ground.a) * smoothstep(0.2, 0.9, textureLod(free_spots, at, 0.0).r)
		* (1.0 - smoothstep(0.72, 0.98, away)) * (1.0 - smoothstep(thin - 0.12, thin, rnd.z));
	if (grow < 0.06 || at.x <= 0.0 || at.y <= 0.0 || at.x >= 1.0 || at.y >= 1.0) {
		VERTEX = vec3(p.x, -50.0, p.y);   // (nothing: all its corners in one spot)
	} else {
		// The height of the ground's own triangle (as IslandTerrain.height_at).
		vec2 f = at * float(n);
		ivec2 c = ivec2(f);
		f -= vec2(c);
		float a = texelFetch(heights, c, 0).r;
		float d = texelFetch(heights, c + ivec2(1), 0).r;
		vec2 slope;
		if (f.x >= f.y) {
			float b = texelFetch(heights, c + ivec2(1, 0), 0).r;
			slope = vec2(b - a, d - b);
		} else {
			float b = texelFetch(heights, c + ivec2(0, 1), 0).r;
			slope = vec2(d - b, b - a);
		}
		vec3 root = vec3(p.x, a + dot(slope, f), p.y);
		slope *= float(n) / (2.0 * extent);

		v_up = UV.y;
		float turn = rnd.w * 6.2831853;
		vec2 side = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xz;
		float h = VERTEX.y * tall * grow * mix(0.75, 1.3, fract(rnd.z * 7.31));
		vec3 v = root + vec3(side.x, h + dot(slope, side) - 0.015, side.y);

		float soft = v_up * v_up;
		// Gusts run over the lawn in long waves.
		float gust = sin(TIME * 1.6 - p.x * 0.30 - p.y * 0.22) + 0.45 * sin(TIME * 2.7 - p.x * 0.75 + p.y * 0.4);
		vec2 bend = vec2(0.80, 0.55) * (0.05 + 0.055 * gust) * tall * 3.0;
		float press = 0.0;
		for (int i = 0; i < 4; i++) {
			vec3 off = root - paws[i].xyz;
			float r = length(off.xz);
			float k = paws[i].w * (1.0 - smoothstep(0.15, 1.15, r)) * (1.0 - smoothstep(0.25, 1.1, abs(off.y)));
			bend += (r > 0.001 ? off.xz / r : vec2(1.0, 0.0)) * (k * 0.30);
			press = max(press, k);
		}
		vec2 out_ = p - ripple.xy;
		float rr = length(out_);
		float ring = ripple.w * (1.0 - smoothstep(0.0, 0.75, abs(rr - ripple.z)));
		bend += out_ / max(rr, 0.001) * (ring * 0.32);
		v.xz += bend * soft * grow;
		v.y -= (press * 0.55 + dot(bend, bend) * 0.8) * h;
		VERTEX = v;
		NORMAL = normalize(vec3(-slope.x, 1.0, -slope.y));

		// The colour of the ground right here, as stylized_world.gdshaderinc paints it.
		vec2 w = (MODEL_MATRIX * vec4(root, 1.0)).xz;
		float big = textureLod(detail_tex, w * 0.33 * 0.13 + vec2(0.37, 0.61), 0.0).r;
		float dr = textureLod(detail_tex, w * 0.33, 2.0).r;
		vec3 col = srgb_to_linear(ground.rgb);
		col *= 1.0 + (dr - 0.5) * 0.16 + (big - 0.5) * 0.14;
		col = mix(col, col * vec3(1.12, 1.07, 0.80), smoothstep(0.5, 0.85, big) * 0.8);
		vec2 cp = w * 0.042 + vec2(TIME * 0.032, TIME * 0.019);
		float c1 = sin(cp.x) * cos(cp.y);
		float c2 = sin(cp.x * 1.73 - cp.y * 1.29 + 1.4) * cos(cp.x * 0.81 + cp.y * 1.61);
		col *= mix(1.0, 0.88, smoothstep(0.18, 0.68, 0.5 + 0.34 * c1 + 0.24 * c2) * (1.0 - smoothstep(0.45, 0.78, night_amount)));
		// Each tuft a little different, and lighter where the wind lays it over.
		col *= 0.95 + 0.12 * fract(rnd.w * 5.7);
		v_col = mix(col * 0.90, col * vec3(1.24, 1.20, 1.0) + vec3(0.012, 0.016, 0.0), v_up)
			* (1.0 + soft * (0.07 * gust + 0.18 * ring));
		vec3 wv = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
		float thru = max(dot(normalize(wv - CAMERA_POSITION_WORLD), light_dir), 0.0);
		v_thru = thru * thru * thru * mix(0.16, 0.6, v_up);
	}
}

void fragment() {
	// (Both faces of a blade are lit like the ground it grows from.)
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = v_col;
	ROUGHNESS = 0.9;
	EMISSION = v_col * light_tint * vec3(1.15, 1.05, 0.55) * v_thru;
}
