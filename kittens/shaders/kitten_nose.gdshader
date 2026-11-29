// Soft, slightly moist kitten nose with nostrils.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 nose_color : source_color = vec3(0.93, 0.56, 0.6);

varying vec3 v_q;

void vertex() {
	v_q = CUSTOM0.xyz;
}

void fragment() {
	vec3 q = v_q;
	vec3 c = nose_color * mix(0.85, 1.08, smoothstep(-0.6, 0.8, q.y));
	vec2 n1 = (q.xy - vec2(0.42, -0.3)) / vec2(0.22, 0.14);
	vec2 n2 = (q.xy - vec2(-0.42, -0.3)) / vec2(0.22, 0.14);
	float nost = (1.0 - smoothstep(0.7, 1.0, min(length(n1), length(n2)))) * smoothstep(0.1, 0.4, q.z);
	c = mix(c, c * 0.25, nost);
	ALBEDO = c;
	ROUGHNESS = 0.32;
	SPECULAR = 0.6;
}
