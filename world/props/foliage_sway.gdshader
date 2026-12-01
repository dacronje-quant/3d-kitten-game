// GPU wind-swaying shader for grass tufts, flowers, and underwater kelp.
// Uses COLOR.a as the sway weight (0.0 at roots/base, 1.0 at tips).
// Tufts share the terrain's big sunny patches (same detail texture) so the
// grass reads as one lawn, and tips catch a little warm light. Grass near the
// kitten (player_pos, set each physics frame) bends away from her paws.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

uniform float sway_strength = 0.095;
uniform float sway_speed = 2.1;
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

varying float v_patch;
varying float v_tip;
uniform vec3 player_pos = vec3(0.0, -999.0, 0.0);
uniform float bend_radius = 1.45;
uniform float bend_strength = 0.42;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * sway_speed + w.x * 0.42 + w.z * 0.35)
		+ 0.4 * sin(TIME * (sway_speed * 1.76) - w.x * 0.85 + w.z * 0.6);
	float sway = COLOR.a * COLOR.a * sway_strength;
	VERTEX.x += gust * sway;
	VERTEX.z += gust * 0.55 * sway;
	// Same large-octave lookup as stylized_world.gdshaderinc's "big" blotch.
	v_patch = textureLod(detail_tex, w.xz * 0.33 * 0.13 + vec2(0.37, 0.61), 0.0).r;
	v_tip = COLOR.a;
	vec3 diff = w - player_pos;
	float h_dist = length(diff.xz);
	float v_ok = 1.0 - smoothstep(0.4, 1.8, abs(diff.y));
	float push = (1.0 - smoothstep(0.1, bend_radius, h_dist)) * v_ok * COLOR.a * COLOR.a;
	if (push > 0.001) {
		vec2 dir_xz = h_dist > 0.001 ? diff.xz / h_dist : vec2(1.0, 0.0);
		vec3 bend_w = vec3(dir_xz.x, -0.35, dir_xz.y) * (push * bend_strength);
		// World offset back into the tuft's own space (inverse, so scaled tufts bend right too).
		VERTEX += inverse(mat3(MODEL_MATRIX)) * bend_w;
	}
}

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	alb *= 1.0 + (v_patch - 0.5) * 0.14;
	alb = mix(alb, alb * vec3(1.12, 1.07, 0.80), smoothstep(0.5, 0.85, v_patch) * 0.8);
	// Darker roots, sunlit tips.
	alb *= mix(0.78, 1.08, v_tip);
	ALBEDO = alb;
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
	BACKLIGHT = alb * 0.3;
	RIM = 0.1;
	RIM_TINT = 0.4;
}
