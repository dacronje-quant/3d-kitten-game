// The flowers and ribbons in Rapunzel's hair: plain soft colours that move along with it.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://world/landmarks/golden_hair.gdshaderinc"

uniform float magic = 0.0;
uniform float night = 0.0;

void vertex() {
	VERTEX = make_room(VERTEX, CUSTOM0, CAMERA_POSITION_WORLD, MODEL_MATRIX);
	VERTEX += sway(CUSTOM0.w > 0.0 ? CUSTOM0.y : VERTEX.y);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	RIM = 0.35;
	RIM_TINT = 0.4;
	EMISSION = COLOR.rgb * (0.10 + night * 0.12 + magic * 0.5);
}
