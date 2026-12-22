// One layer of shell fur. The Kitten chains N of these through next_pass, each
// with a higher shell_h, so the skinned mesh is drawn as a stack of hair slices.
// The strands live in rest-pose space, so the fur moves with the body.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://kittens/shaders/kitten_coat.gdshaderinc"

uniform float shell_h = 0.5;   // 0 = skin, 1 = fur tips
uniform float alone = 0.0;     // 1 = the only shell drawn (far away): closed all over, or fluffy tips show holes

varying float v_up;

void vertex() {
	v_up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	v_rest = CUSTOM0.xyz;
	v_region = int(CUSTOM0.w + 0.5);
	v_mask = CUSTOM1;
	// Keep the shells close together in profile, especially on long ruffs.
	// Otherwise the gaps between slices show through as detached outlines.
	vec3 eye = normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float facing = abs(dot(eye, normalize(MODELVIEW_NORMAL_MATRIX * NORMAL)));
	float reach = fur_length * CUSTOM1.z;
	float long_hair = smoothstep(0.002, 0.019, reach);
	float compress = (1.0 - smoothstep(0.03, 0.62, facing) * 0.69) * long_hair;
	float height = mix(shell_h, 0.62, 0.875 * compress);
	float len = reach * height;
	vec3 down = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	VERTEX += NORMAL * len + down * (fur_gravity * len * height * 0.7);
}

void fragment() {
	// Strand mask: one tapered strand per cell of a rotated 3D lattice.
	vec3 q = mat3(vec3(0.8, 0.36, -0.48), vec3(-0.6, 0.48, -0.64), vec3(0.0, 0.8, 0.6))
		* (v_rest * 580.0 * fur_density);
	vec3 cell = floor(q);
	vec3 rnd = k_hash3(cell);
	vec3 fp = fract(q) - 0.5 - (rnd - 0.5) * 0.45;
	// Derivatives must be taken before any discard (undefined on mobile GPUs).
	float footprint = clamp(length(fwidth(q)) * 0.7 - 0.3, 0.0, 1.0);
	// Strands finer than a pixel would sparkle along her outline with every step. From
	// there on the fur closes into a soft solid coat, whose edge is smoothed properly.
	float close_up = (1.0 - smoothstep(0.35, 0.85, footprint)) * (1.0 - alone);
	float strand_len = mix(0.70, 0.52 + 0.46 * rnd.x, close_up);
	float hh = shell_h / strand_len;
	if (hh > 1.0) {
		discard;
	}
	float radius = mix(2.0, mix(mix(0.88, 0.055, hh), mix(1.2, 0.5, hh), footprint), close_up);
	if (length(fp) > radius) {
		discard;
	}
	if (v_region == 1) {
		vec3 face = kitten_face(UV, UV2.x, mouth_open);
		if (face.x + face.y > 0.15) {
			discard;
		}
	}
	vec3 alb;
	vec3 emi;
	float r;
	float mt;
	kitten_coat(v_rest, v_mask, v_region, COLOR, UV, UV2, shell_h, TIME, alb, emi, r, mt);
	// Self-shadowing: dark roots and light, airy tips.
	alb *= mix(root_shade, 1.025, shell_h) * (0.987 + 0.026 * mix(0.5, rnd.y, close_up));
	ALBEDO = coat_light(alb, v_up, dot(NORMAL, VIEW), COLOR.b);
	EMISSION = emi * (0.6 + 0.4 * shell_h);
	ROUGHNESS = r;
	METALLIC = mt * 0.7;
	SPECULAR = 0.12;
	RIM = 0.04;
	RIM_TINT = 0.7;
	if (v_region == 5) {
		BACKLIGHT = inner_ear_color * 0.25 * UV2.x;
	}
}
