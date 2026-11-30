// GPU wind-swaying shader for grass tufts, flowers, and underwater kelp.
// Uses COLOR.a as the sway weight (0.0 at roots/base, 1.0 at tips).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

uniform float sway_strength = 0.095;
uniform float sway_speed = 2.1;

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
}

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	ALBEDO = alb;
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
	BACKLIGHT = alb * 0.22;
	RIM = 0.1;
	RIM_TINT = 0.4;
}
