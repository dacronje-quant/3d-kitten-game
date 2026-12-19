// Tropical fish schools, animated entirely on the GPU (zero script cost).
// Each MultiMesh instance sits at its school's centre; the shader swims it
// round the school, wiggles the tail, and darts it away from the kitten.
//   INSTANCE_CUSTOM: x = start angle (also tail phase), y = tail speed,
//                    z = orbit radius, w = orbit speed (sign = direction)
//   instance colour: rgb = body colour, a = fish size
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Set once per frame by SeaLife.
uniform vec3 player_pos = vec3(0.0, -1000.0, 0.0);
uniform float flee_radius = 6.0;

#include "res://world/critters/cornea.gdshaderinc"
varying vec3 v_color;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	float a = INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.w;
	float r = INSTANCE_CUSTOM.z;
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 pos = centre + vec3(cos(a) * r, sin(TIME * 2.2 + a) * 0.1, sin(a) * r);
	// Dart away from the kitten (smoothly, with a faster swim).
	vec2 away = pos.xz - player_pos.xz;
	float hd = length(away);
	float push = (1.0 - smoothstep(flee_radius * 0.35, flee_radius, hd)) * flee_radius * 0.45;
	vec2 flee = hd > 0.01 ? away / hd * push : vec2(0.0);
	pos.xz += flee;
	float dir = sign(INSTANCE_CUSTOM.w);
	vec3 tang = normalize(vec3(-sin(a) * dir, 0.0, cos(a) * dir) + vec3(flee.x, 0.0, flee.y) * 0.2);
	float yaw = atan(tang.x, tang.z);

	// Local fish: tail wiggle (faster while fleeing), size, heading.
	vec3 lv = VERTEX;
	float stripe_z = lv.z;
	float tail_w = clamp(-lv.z * 2.4, 0.0, 1.0);
	float spd = max(INSTANCE_CUSTOM.y, 7.0) * (1.0 + push * 0.5);
	lv.x += sin(TIME * spd + INSTANCE_CUSTOM.x - lv.z * 5.0) * 0.08 * tail_w * tail_w;
	lv *= COLOR.a;
	float cy = cos(yaw);
	float sy = sin(yaw);
	vec3 wv = vec3(lv.x * cy + lv.z * sy, lv.y, -lv.x * sy + lv.z * cy);
	vec3 wn = vec3(NORMAL.x * cy + NORMAL.z * sy, NORMAL.y, -NORMAL.x * sy + NORMAL.z * cy);

	// Back into the instance's space (it is a pure translation + parent).
	mat4 inv = inverse(MODEL_MATRIX);
	VERTEX = (inv * vec4(pos + wv, 1.0)).xyz;
	NORMAL = normalize((inv * vec4(wn, 0.0)).xyz);
	// Ivory bands wrap around the middle of the body and tail stock.
	float band = 1.0 - smoothstep(0.017, 0.062, min(abs(stripe_z - 0.06), abs(stripe_z + 0.16)));
	v_color = mix(COLOR.rgb, vec3(1.0, 0.95, 0.88), 0.86 * band);
}

void fragment() {
	float aa = clamp(length(fwidth(UV2)) * 0.44, 0.009, 0.16);
	if (UV.x >= 7.0) {
		float shine;
		ALBEDO = cornea(UV2, vec3(0.26, 0.12, 0.05), 1.0, aa, shine);
		EMISSION = vec3(shine);
	} else {
		ALBEDO = srgb_to_linear(v_color);
	}
	ROUGHNESS = 0.46;
	SPECULAR = 0.25;
	RIM = 0.09;
	RIM_TINT = 0.6;
}
