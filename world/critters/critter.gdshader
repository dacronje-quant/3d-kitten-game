// The hidden critters: soft toy colours painted by vertex colour, with a rim of light
// so they read against grass and sand. COLOR.a below 1 glows by itself (a firefly's
// tail, the phoenix's flames, the moon rabbit): 0 = brightest.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

global uniform float daylight;   // 1 by day, hardly any at night (see DayNight)

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	float lamp = 1.0 - COLOR.a;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
	RIM = 0.3;
	RIM_TINT = 0.55;
	// A little light of their own keeps them cheerful in the blue shade of the sky.
	EMISSION = COLOR.rgb * (0.08 * daylight + lamp * 1.5);
}
