// One layer of a critter's fluff, drawn over its skin with next_pass. Only furry and downy
// skin grows any (UV.x keeps how long, see CritterKit.pile); eyes, noses and beaks don't.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

global uniform float daylight;
#include "res://world/critters/critter_coat.gdshaderinc"

uniform float shell_h = 0.5;   // 0 = skin, 1 = the tips of the hairs
varying vec3 rest;
varying float up;
varying float fluff;

void vertex() {
	rest = VERTEX;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	if (UV.x > 1.5) {
		fluff = 0.0;
		VERTEX = vec3(0.0);
	} else {
		fluff = fract(UV.x) / 0.45 * fur_near(MODELVIEW_MATRIX, PROJECTION_MATRIX, MODEL_MATRIX);
		float len = 0.04 * fluff * shell_h;
		vec3 down = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
		VERTEX += NORMAL * len + down * (len * shell_h * 0.35);
	}
}

void fragment() {
	// One tapered hair in each cell of a tilted grid that sits still in her skin.
	vec3 q = mat3(vec3(0.8, 0.36, -0.48), vec3(-0.6, 0.48, -0.64), vec3(0.0, 0.8, 0.6)) * (rest * 118.0);
	// (Taken before any discard: undefined after it on some tablets.)
	float footprint = clamp(length(fwidth(q)) * 0.7 - 0.3, 0.0, 1.0);
	float pixel = length(fwidth(rest));
	vec3 cell = floor(q);
	vec3 rnd = vec3(grain(cell), grain(cell + 17.0), grain(cell + 41.0));
	// Hairs finer than a pixel close into a soft solid coat, so they never sparkle.
	float close_up = 1.0 - smoothstep(0.35, 0.85, footprint);
	float hh = shell_h / mix(0.62, 0.74 + 0.5 * rnd.x, close_up);
	float radius = mix(2.0, mix(0.86, 0.16, hh), close_up);
	if (fluff < 0.03 || hh > 1.0 || length(fract(q) - 0.5 - rnd * 0.4) > radius) {
		discard;
	}
	float ao = UV.y > 0.0 ? UV.y : 1.0;
	float top = smoothstep(-0.91, 0.88, up);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sheen = edge * edge * (0.23 + top * 0.77);
	vec3 col = COLOR.rgb * (1.0 + nap(rest, pixel));
	col += vec3(0.065, 0.052, 0.042) * sheen * (0.45 + 0.55 * top);
	col *= mix(1.0, mix(0.80, 1.06, shell_h) * (1.0 + 0.10 * rnd.y * close_up), fluff);
	vec3 lit = coat_lit(col, top, sheen);
	ao = mix(ao, 1.0, 0.3 * shell_h * fluff);
	ALBEDO = lit * ao;
	EMISSION = (lit * 0.026 * daylight + col * (1.0 - COLOR.a) * 0.93) * ao;
	ROUGHNESS = 0.87;
	SPECULAR = 0.11;
	RIM = 0.05;
	RIM_TINT = 0.63;
}
