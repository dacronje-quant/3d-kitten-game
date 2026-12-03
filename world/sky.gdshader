shader_type sky;
// Whisker Isles sky: soft gradient, sun/moon disc with golden horizon warmth,
// gentle high-altitude cirrus clouds, twinkly stars, and a soft northern aurora
// at night. No TIME anywhere: a sky shader that reads TIME switches Godot's
// sky to real-time mode and re-bakes the radiance map every frame, which is
// expensive on the Tab S9 (the 3D SkyClouds already drift).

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

// In whole numbers: two cells must agree to the last bit on the corner they share, or there is
// a hard edge through the clouds.
float corner(ivec2 p) {
	uvec2 q = uvec2(p + 4096);
	uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float vnoise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = corner(i);
	float b = corner(i + ivec2(1, 0));
	float c = corner(i + ivec2(0, 1));
	float d = corner(i + ivec2(1, 1));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.13 + vec2(5.2, 1.3)) * 0.35;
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
		float sun_dot = clamp(dot(d, LIGHT0_DIRECTION), -1.0, 1.0);
		float ang = acos(sun_dot);
		float disc = 1.0 - smoothstep(disc_size * 0.85, disc_size, ang);
		vec3 off = normalize(LIGHT0_DIRECTION + vec3(0.03, 0.02, 0.0));
		float bite = 1.0 - smoothstep(disc_size * 0.75, disc_size * 0.9, acos(clamp(dot(d, off), -1.0, 1.0)));
		disc *= 1.0 - bite * moon * 0.85;
		col += disc_color * disc * mix(1.6, 1.05, moon);
		col += disc_color * exp(-ang * 4.6) * glow;
		// Warm atmospheric horizon band around the sun (extra cozy at sunset).
		float horiz_warm = exp(-abs(d.y) * 7.5) * pow(max(sun_dot * 0.5 + 0.5, 0.0), 3.0);
		col += disc_color * horiz_warm * glow * (1.0 - moon * 0.75) * 0.45;
	}

	// Wispy high-altitude cirrus clouds (skipped in cubemap pass).
	if (d.y > 0.03 && !AT_CUBEMAP_PASS) {
		vec2 sky_uv = d.xz / (d.y + 0.24) * 1.45;
		float n = fbm2(sky_uv);
		float wisps = smoothstep(0.54, 0.84, n) * smoothstep(0.03, 0.22, d.y) * smoothstep(0.92, 0.35, d.y);
		vec3 cloud_col = mix(vec3(1.0, 0.99, 0.97), horizon_color * 1.12, 0.45);
		col = mix(col, cloud_col, wisps * mix(0.28, 0.07, stars));
	}

	// Soft pastel northern aurora ribbon at night.
	if (stars > 0.25 && d.y > 0.05 && d.y < 0.58 && !AT_CUBEMAP_PASS) {
		float north = smoothstep(0.05, 0.75, -d.z);
		float wave_y = 0.22 + 0.08 * sin(d.x * 5.2) + 0.04 * cos(d.x * 9.5);
		float band = exp(-abs(d.y - wave_y) * 18.0);
		float curtain = 0.55 + 0.45 * sin(d.x * 16.0 + sin(d.y * 12.0));
		vec3 aur_col = mix(vec3(0.26, 0.95, 0.78), vec3(0.62, 0.48, 1.0), smoothstep(0.14, 0.38, d.y));
		col += aur_col * band * curtain * north * smoothstep(0.25, 0.95, stars) * smoothstep(0.05, 0.14, d.y) * 0.24;
	}

	// Stars: skipped when baking the radiance map, seamless round the sky.
	if (stars > 0.0 && d.y > 0.0 && d.y < 0.97 && !AT_CUBEMAP_PASS) {
		vec2 uv = vec2(atan(d.x, d.z) / PI * 240.0, d.y * 114.0);
		vec2 cell = floor(uv);
		vec2 f = fract(uv) - 0.5;
		float r = hash(cell);
		if (r > 0.89) {
			vec2 o = vec2(hash(cell + 1.7), hash(cell + 3.1)) - 0.5;
			float sz = mix(0.14, 0.21, smoothstep(0.95, 0.995, r));
			float s = smoothstep(sz, 0.0, length(f - o * 0.58));
			float bright = 0.55 + 0.45 * hash(cell + 5.3);
			vec3 tint = mix(vec3(0.86, 0.93, 1.0), vec3(1.0, 0.94, 0.82), hash(cell + 9.1));
			col += tint * s * stars * bright * smoothstep(0.0, 0.22, d.y) * smoothstep(0.97, 0.9, d.y);
		}
	}
	COLOR = col;
}
