// Lightweight tropical fish shader for MultiMeshInstance3D.
// Wiggles the tail smoothly in local space and tints with instance color.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	float tail_w = clamp(-VERTEX.z * 2.4, 0.0, 1.0);
	float phase = INSTANCE_CUSTOM.x;
	float spd = max(INSTANCE_CUSTOM.y, 7.0);
	VERTEX.x += sin(TIME * spd + phase - VERTEX.z * 5.0) * 0.08 * tail_w * tail_w;
}

void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	ROUGHNESS = 0.35;
	SPECULAR = 0.55;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
