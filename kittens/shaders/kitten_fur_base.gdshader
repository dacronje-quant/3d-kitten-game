// Kitten fur base pass: the skin and fur roots, plus face details (mouth, toe beans).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://kittens/shaders/kitten_coat.gdshaderinc"

varying float v_up;

void vertex() {
	v_up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	v_rest = CUSTOM0.xyz;
	v_region = int(CUSTOM0.w + 0.5);
	v_mask = CUSTOM1;
}

void fragment() {
	vec3 alb;
	vec3 emi;
	float r;
	float mt;
	kitten_coat(v_rest, v_mask, v_region, COLOR, UV, UV2, 0.0, TIME, alb, emi, r, mt);
	alb *= root_shade;
	if (v_region == 1) {
		vec3 face = kitten_face(UV, UV2.x, mouth_open);
		alb = mix(alb, mouth_color, face.x);
		alb = mix(alb, mix(vec3(0.22, 0.05, 0.07), vec3(0.95, 0.45, 0.55), face.z), face.y);
		emi *= 1.0 - max(face.x, face.y);
	}
	ALBEDO = coat_light(alb, v_up, dot(NORMAL, VIEW), COLOR.b);
	EMISSION = emi;
	ROUGHNESS = r;
	METALLIC = mt;
	SPECULAR = 0.12;
	RIM = 0.04;
	RIM_TINT = 0.6;
	if (v_region == 5) {
		BACKLIGHT = inner_ear_color * 0.35 * UV2.x;
	}
}
