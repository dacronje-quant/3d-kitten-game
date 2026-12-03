// Rapunzel's balcony: smooth, clean colours with a soft edge of light, like toys.
// COLOR.a below 1 = a lamp or a lit window. Shapes make room for the camera by themselves
// (see MeshKit.shy), so CamFade leaves this alone: CAM_FADE.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

void vertex() {
	if (CUSTOM0.w != 0.0) {
		vec3 to = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
		if (CUSTOM0.w < 0.0) {
			to.y = max(abs(to.y) - 7.0, 0.0);
		}
		VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(0.15, CUSTOM0.w < 0.0 ? 0.9 : 1.5, length(to) - abs(CUSTOM0.w)));
	}
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	float lamp = 1.0 - COLOR.a;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	RIM = 0.4 * COLOR.a;
	RIM_TINT = 0.5;
	EMISSION = COLOR.rgb * (0.06 + lamp * 0.85);
}
