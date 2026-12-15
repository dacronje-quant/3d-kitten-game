// Soft, slightly moist kitten nose with nostrils.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 nose_color : source_color = vec3(0.93, 0.56, 0.6);
uniform float own = 0.0;          // 1 = part of it is her own colour, like a kittycorn's fur
global uniform float daylight;    // 1 by day, hardly any at night (see DayNight)

varying vec3 v_q;

void vertex() {
	v_q = CUSTOM0.xyz;
}

void fragment() {
	vec3 q = v_q;
	// A soft notch at the centre and two curved nostril folds.
	vec2 nose = vec2(abs(q.x), q.y);
	vec3 c = nose_color * mix(vec3(0.51, 0.33, 0.44), vec3(1.12, 0.94, 0.88), smoothstep(-0.85, 0.59, q.y));
	float split = 1.0 - smoothstep(0.0, 0.048, nose.x);
	c *= 1.0 - 0.38 * split * (1.0 - smoothstep(-0.67, 0.19, q.y));
	vec2 n = nose - vec2(0.5, -0.26);
	n.y -= n.x * 0.40 - n.x * n.x * 0.92;
	float fold = length(n / vec2(0.265, 0.158));
	float nost = (1.0 - smoothstep(0.44, 1.05, fold)) * smoothstep(0.1, 0.4, q.z);
	c = mix(c, c * vec3(0.19, 0.12, 0.16), nost);
	vec2 shine = (q.xy - vec2(-0.18, 0.45)) / vec2(0.52, 0.2);
	c += vec3(0.115, 0.058, 0.06) * max(1.0 - dot(shine, shine), 0.0) * q.z;
	EMISSION = c * vec3(0.42, 0.36, 0.2) * (own * daylight);
	ALBEDO = c * mix(1.0, 0.78, own * daylight);
	ROUGHNESS = 0.46;
	SPECULAR = 0.46;
}
