// Storybook stylized world shader for MeshKit geometry and island terrain.
// Decodes sRGB vertex colors to linear, adds gentle world-space painterly
// micro-grain, warm lambert-wrap shading, and a soft rim sheen.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

varying vec3 v_world;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	// Soft world-space painterly micro-variation (no texture lookups, mobile-fast).
	float g1 = sin(v_world.x * 1.37 + v_world.z * 0.91) * sin(v_world.z * 1.63 - v_world.y * 1.15);
	float g2 = sin((v_world.x + v_world.y) * 3.1 - v_world.z * 2.7);
	float grain = 1.0 + (g1 * 0.022 + g2 * 0.013);
	ALBEDO = alb * grain;
	ROUGHNESS = 0.84;
	SPECULAR = 0.28;
	RIM = 0.12;
	RIM_TINT = 0.55;
}
