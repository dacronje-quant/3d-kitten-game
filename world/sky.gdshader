shader_type sky;
// Whisker Isles sky: a soft gradient, the sun (or moon) disc from the first
// DirectionalLight3D, and twinkly stars that fade in at night.

uniform vec3 top_color : source_color = vec3(0.36, 0.6, 0.95);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.9, 0.98);
uniform vec3 ground_color : source_color = vec3(0.2, 0.42, 0.62);
uniform vec3 disc_color : source_color = vec3(1.0, 0.95, 0.8);
uniform float sky_curve = 0.12;
uniform float disc_size = 0.045;
uniform float glow = 0.25;
uniform float stars = 0.0;
uniform float moon = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float v_angle = acos(clamp(d.y, -1.0, 1.0));
	vec3 col;
	if (d.y >= 0.0) {
		float c = 1.0 - v_angle / (PI * 0.5);
		col = mix(horizon_color, top_color, clamp(1.0 - pow(max(1.0 - c, 0.0), 1.0 / sky_curve), 0.0, 1.0));
	} else {
		float c = (v_angle - PI * 0.5) / (PI * 0.5);
		col = mix(horizon_color, ground_color, clamp(1.0 - pow(max(1.0 - c, 0.0), 50.0), 0.0, 1.0));
	}
	if (LIGHT0_ENABLED) {
		float ang = acos(clamp(dot(d, LIGHT0_DIRECTION), -1.0, 1.0));
		float disc = 1.0 - smoothstep(disc_size * 0.85, disc_size, ang);
		// A crescent shadow makes the night disc read as a moon.
		vec3 off = normalize(LIGHT0_DIRECTION + vec3(0.03, 0.02, 0.0));
		float bite = 1.0 - smoothstep(disc_size * 0.75, disc_size * 0.9, acos(clamp(dot(d, off), -1.0, 1.0)));
		disc *= 1.0 - bite * moon * 0.85;
		col += disc_color * disc * mix(1.6, 1.0, moon);
		col += disc_color * exp(-ang * 5.0) * glow;
	}
	// Stars: skipped when baking the radiance map (nothing reflects them),
	// a whole number of cells round the sky (no seam), faded near the top.
	if (stars > 0.0 && d.y > 0.0 && d.y < 0.97 && !AT_CUBEMAP_PASS) {
		vec2 uv = vec2(atan(d.x, d.z) / PI * 240.0, d.y * 114.0);
		vec2 cell = floor(uv);
		vec2 f = fract(uv) - 0.5;
		float r = hash(cell);
		if (r > 0.9) {
			vec2 o = vec2(hash(cell + 1.7), hash(cell + 3.1)) - 0.5;
			float s = smoothstep(0.16, 0.0, length(f - o * 0.6));
			// (No TIME here: a static sky keeps the radiance map from re-rendering every frame.)
			float bright = 0.55 + 0.45 * hash(cell + 5.3);
			col += vec3(1.0, 0.96, 0.85) * s * stars * bright * smoothstep(0.0, 0.25, d.y) * smoothstep(0.97, 0.9, d.y);
		}
	}
	COLOR = col;
}
