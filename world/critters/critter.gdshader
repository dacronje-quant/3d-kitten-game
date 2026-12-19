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

#include "res://world/critters/cornea.gdshaderinc"

float grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.103, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z) - 0.5;
}

// Follow the coat away from the centre of the face. Use two lengths of
// tapered locks. The fine layer fades first as the animal recedes.
float nap(vec3 p, float pixel) {
	p.x *= 1.0 + 0.38 * p.y;
	p.z -= 0.41 * p.y;
	p.xz += sin(p.y * 17.0 + p.zx * 8.0) * 0.003;
	vec3 lock = p * vec3(71.0, 17.0, 66.0);
	float w = fract(lock.y);
	float low = mix(grain(floor(lock)), grain(floor(lock) + vec3(0.0, 1.0, 0.0)), smoothstep(0.0, 1.0, w));
	float hair = grain(floor(p * vec3(208.0, 31.0, 181.0)));
	return low * 0.19 * (1.0 - smoothstep(0.005, 0.021, pixel))
		+ hair * 0.26 * (1.0 - smoothstep(0.002, 0.009, pixel));
}

// Each flight feather has a local shaft and paired rows of swept barbs.
// Filter both features in feather space so they never sparkle during flaps.
float plume(vec2 st, float footprint) {
	float x = abs(st.x);
	float t = st.y - 1.0;
	float shaft = 1.0 - smoothstep(0.016, 0.064 + footprint, x + t * 0.026);
	float barb = cos(113.0 * (t - x * (0.16 + 0.09 * x)));
	float tip = 1.0 - smoothstep(0.63, 0.97, t);
	return shaft * tip * 0.39 * (1.0 - smoothstep(0.04, 0.24, footprint))
		+ 0.095 * barb * (1.0 - smoothstep(0.012, 0.055, footprint));
}

void fragment() {
	int finish = int(UV.x + 0.5);
	float ao = UV.y > 0.0 ? UV.y : 1.0;  // Habitat props share this shader without UVs.
	float footprint = length(fwidth(UV2));
	float aa = clamp(footprint * 0.44, 0.009, 0.16);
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
			if (finish == 1 && UV2.y > 0.5) {
				float feather = plume(UV2, footprint);
				col += feather * (col + vec3(0.065));
				gloss = 0.34;
			} else {
				col *= 1.0 + nap(rest, pixel);
				gloss = finish == 1 ? 0.21 : 0.06;
			}
			// Warm light through fine guard hairs on the sunward edge.
			col += vec3(0.065, 0.052, 0.042) * sheen * (0.45 + 0.55 * top);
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
				// Cool grazing reflections on chitin, warmer towards the light.
				col += sheen * mix(vec3(0.028, 0.09, 0.17), vec3(0.13, 0.08, 0.06), top);
				gloss = 0.76;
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
