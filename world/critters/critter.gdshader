// One opaque surface per animated part, including the eyes. UV.x follows CritterKit.Finish.
// All patterns use rest coordinates, so head turns and wing flaps carry the paint with them.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

global uniform float daylight;
varying vec3 rest;
varying float up;

void vertex() {
	rest = VERTEX;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

float disc(vec2 v, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, length(v));
}

// Paired reflections, the upper lid shadow and a pool of light under the pupil.
vec3 cornea(vec2 p, vec3 iris, float bead, float aa, out float shine) {
	float d = length(p);
	float lower = smoothstep(-0.4, 0.78, -p.y);
	float angle = atan(p.y, p.x + 0.00001);
	float fibres = sin(angle * 41.0 + sin(angle * 13.0) * 2.0 + d * 4.0);
	fibres *= 1.0 - smoothstep(0.014, 0.085, aa);
	vec3 ink = vec3(0.014, 0.006, 0.017);
	float value = max(iris.r, max(iris.g, iris.b));
	vec3 hue = mix(vec3(0.24, 0.13, 0.065), iris / max(0.15, value), smoothstep(0.003, 0.13, value));
	vec3 c = hue * (0.14 + 0.92 * lower) * (1.0 + 0.16 * fibres);
	float arc = 1.0 - smoothstep(0.01, 0.16, abs(d - 0.71));
	c += (vec3(0.17, 0.17, 0.125) + 0.19 * hue) * lower * arc;
	c = mix(c, ink, smoothstep(0.74, 0.92, d));
	vec3 pupil = mix(vec3(0.008, 0.002, 0.014), vec3(0.045, 0.028, 0.065), smoothstep(0.05, 0.72, p.y));
	c = mix(c, pupil, disc(p * vec2(1.03, 0.98), 0.58 + 0.10 * bead, aa));
	c += vec3(0.056, 0.093, 0.157) * smoothstep(-0.04, 0.19, p.y - 0.53 * p.x * p.x)
		* (1.0 - smoothstep(0.36, 0.88, length(p)));
	shine = disc(p - vec2(-0.285, 0.325), 0.18, aa)
		+ 0.9 * disc(p - vec2(-0.014, 0.463), 0.067, aa)
		+ 0.72 * disc(p - vec2(0.34, -0.36), 0.071, aa);
	c += vec3(0.09, 0.13, 0.19) * disc(p - vec2(-0.285, 0.325), 0.18, 0.19);
	return mix(c, vec3(0.94, 0.98, 1.0), shine);
}

float grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.103, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z) - 0.5;
}

void fragment() {
	int finish = int(UV.x + 0.5);
	float ao = UV.y > 0.0 ? UV.y : 1.0;  // Habitat props share this shader without UVs.
	float aa = clamp(length(fwidth(UV2)) * 0.44, 0.009, 0.16);
	float pixel = length(fwidth(rest));
	float top = smoothstep(-0.91, 0.88, up);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sheen = edge * edge * (0.23 + top * 0.77);
	vec3 col = COLOR.rgb;
	float gloss = 0.0;
	float lamp = 1.0 - COLOR.a;
	if (finish >= 7) {
		float shine;
		col = cornea(UV2, col, step(7.5, UV.x), aa, shine);
		ALBEDO = col;
		EMISSION = col * (0.12 + daylight * 0.13) + vec3(1.15 * shine);
		ROUGHNESS = 0.36;
		SPECULAR = 0.075;
	} else {
		if (finish <= 1) {
			// Short strokes follow the nap. Filter them out at book-icon size.
			vec3 p = rest * vec3(166.0, 45.0, 145.0);
			p.x += 0.17 * p.z + 0.5 * p.y;
			float fluff = grain(floor(p)) + 0.64 * grain(floor(p * 1.83));
			col *= 1.0 + 0.18 * fluff * (1.0 - smoothstep(0.003, 0.012, pixel));
			if (finish == 1) {
				gloss = 0.2;
				col += sheen * vec3(0.013, 0.021, 0.048);
			}
		} else if (finish == 2) {
			vec2 p = vec2((rest.x + rest.z) * 23.0, rest.y * 30.0);
			p.x += 0.5 * mod(floor(p.y), 2.0);
			vec2 q = fract(p) - 0.5;
			float scallop = smoothstep(0.29, 0.5, length(q * vec2(1.0, 0.76)));
			col *= 1.0 + (0.06 - 0.17 * scallop) * (1.0 - smoothstep(0.008, 0.026, pixel));
			gloss = 0.43;
		} else {
			gloss = finish == 6 ? 0.4 : 0.65;
			if (finish == 4) {
				col += sheen * vec3(0.05, 0.06, 0.085);
				gloss = 0.82;
			}
			if (finish == 5) {
				col += col * edge * 0.3 + vec3(0.13, 0.07, 0.093) * sheen;
				gloss = 0.95;
			}
		}
		vec3 shade = mix(vec3(0.48, 0.41, 0.50), vec3(0.99, 0.96, 0.94), top);
		vec3 lit = col * shade + (col * 0.20 + vec3(0.038, 0.041, 0.065)) * sheen;
		ALBEDO = lit * ao;
		EMISSION = (lit * 0.026 * daylight + col * lamp * 0.93) * ao;
		ROUGHNESS = mix(0.87, 0.265, gloss);
		SPECULAR = mix(0.105, 0.40, gloss);
		RIM = 0.04;
		RIM_TINT = 0.63;
	}
}
