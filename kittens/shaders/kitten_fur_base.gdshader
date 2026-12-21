// Kitten fur base pass: the skin and fur roots, plus face details (mouth, toe beans).
shader_type spatial;
render_mode cull_back;

#include "res://kittens/shaders/kitten_coat.gdshaderinc"

void vertex() {
	v_rest = CUSTOM0.xyz;
	v_region = int(CUSTOM0.w + 0.5);
	v_mask = CUSTOM1;
	v_low = kitten_low(v_rest);
}

void fragment() {
	vec3 alb;
	vec3 emi;
	float r;
	float mt;
	kitten_coat(v_rest, v_mask, v_region, COLOR, UV, UV2, 0.0, TIME, alb, emi, r, mt);
	alb *= fur_root(alb, root_shade);
	if (v_region == 1) {
		vec3 face = kitten_face(UV, UV2.x, mouth_open);
		alb = mix(alb, mouth_color, face.x);
		alb = mix(alb, mix(vec3(0.22, 0.05, 0.07), vec3(0.95, 0.45, 0.55), face.z), face.y);
		emi *= 1.0 - max(face.x, face.y);
	}
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = r;
	METALLIC = mt;
	SPECULAR = 0.2;
}

void light() {
	vec3 lit = fur_light(NORMAL, VIEW, LIGHT, LIGHT_COLOR / PI, ATTENUATION, 0.3);
	if (v_region == 5) {
		// The sun glows through her thin ears.
		lit += LIGHT_COLOR / PI * inner_ear_color * (0.35 * UV2.x * ATTENUATION);
	}
	DIFFUSE_LIGHT += lit;
	if (METALLIC > 0.01) {
		// (Only the sparkly skins shine.)
		float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 8.0, ROUGHNESS));
		SPECULAR_LIGHT += LIGHT_COLOR / PI * ALBEDO * (s * METALLIC * ATTENUATION * 1.6);
	}
}
