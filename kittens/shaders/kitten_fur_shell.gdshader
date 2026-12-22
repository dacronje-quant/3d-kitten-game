// One layer of shell fur. The Kitten chains N of these through next_pass, each
// with a higher shell_h, so the skinned mesh is drawn as a stack of hair slices.
// The strands live in rest-pose space, so the fur moves with the body.
shader_type spatial;
render_mode cull_back;

#include "res://kittens/shaders/kitten_coat.gdshaderinc"

uniform float shell_h = 0.5;   // 0 = skin, 1 = fur tips
uniform float alone = 0.0;        // 1 = the only shell drawn (far away): closed all over, or fluffy tips show holes

void vertex() {
	v_rest = CUSTOM0.xyz;
	v_region = int(CUSTOM0.w + 0.5);
	v_mask = CUSTOM1;
	v_low = kitten_low(v_rest);
	float len = fur_length * CUSTOM1.z * shell_h;
	vec3 down = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	// Combed: hair lies back along her body and down her legs, more towards its tip.
	vec3 lie = vec3(0.0);
	if (v_region == 0 || v_region == 1 || v_region == 7) {
		lie = vec3(0.0, -0.30, -0.85);
	} else if (v_region == 2 || v_region == 3) {
		lie = vec3(0.0, -0.80, -0.20);
	}
	lie -= NORMAL * dot(lie, NORMAL);
	VERTEX += NORMAL * len * (1.0 - 0.18 * length(lie) * shell_h)
		+ (lie * 0.85 + down * (fur_gravity * 0.7)) * (len * shell_h);
}

void fragment() {
	// Strand mask: one tapered strand per cell of a rotated 3D lattice.
	vec3 q = mat3(vec3(0.8, 0.36, -0.48), vec3(-0.6, 0.48, -0.64), vec3(0.0, 0.8, 0.6))
		* (v_rest * 420.0 * fur_density);
	vec3 cell = floor(q);
	vec3 rnd = k_hash3(cell);
	vec3 fp = fract(q) - 0.5 - (rnd - 0.5) * 0.45;
	// Derivatives must be taken before any discard (undefined on mobile GPUs).
	float footprint = clamp(length(fwidth(q)) * 0.7 - 0.3, 0.0, 1.0);
	// Strands finer than a pixel would sparkle along her outline with every step. From
	// there on the fur closes into a soft solid coat, whose edge is smoothed properly.
	float close_up = (1.0 - smoothstep(0.35, 0.85, footprint)) * (1.0 - alone);
	float strand_len = mix(0.70, 0.45 + 0.55 * rnd.x, close_up);
	float hh = shell_h / strand_len;
	if (hh > 1.0) {
		discard;
	}
	float radius = mix(2.0, mix(mix(0.78, 0.08, hh), mix(1.2, 0.5, hh), footprint), close_up);
	if (length(fp) > radius) {
		discard;
	}
	if (v_region == 1) {
		vec3 face = kitten_face(UV, UV2.x, mouth_open);
		if (face.x + face.y > 0.15) {
			discard;
		}
		// No hair hangs over the rim of her eyes.
		if (UV2.x > 0.0 && length((vec2(abs(UV.x), UV.y) - eye_at.xy) / eye_at.zw) < 1.09) {
			discard;
		}
	}
	vec3 alb;
	vec3 emi;
	float r;
	float mt;
	kitten_coat(v_rest, v_mask, v_region, COLOR, UV, UV2, shell_h, TIME, alb, emi, r, mt);
	// Self-shadowing: dark roots and light, airy tips.
	alb *= mix(fur_root(alb, root_shade), vec3(1.06), smoothstep(0.0, 0.85, shell_h)) * (0.955 + 0.09 * mix(0.5, rnd.y, close_up));
	ALBEDO = alb;
	EMISSION = emi * (0.6 + 0.4 * shell_h);
	ROUGHNESS = r;
	METALLIC = mt * 0.7;
	SPECULAR = 0.15;
}

void light() {
	vec3 lit = fur_light(NORMAL, VIEW, LIGHT, LIGHT_COLOR / PI, ATTENUATION, shell_h);
	if (v_region == 5) {
		lit += LIGHT_COLOR / PI * inner_ear_color * (0.30 * UV2.x * ATTENUATION);
	}
	DIFFUSE_LIGHT += lit;
	if (METALLIC > 0.01) {
		float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 8.0, ROUGHNESS));
		SPECULAR_LIGHT += LIGHT_COLOR / PI * ALBEDO * (s * METALLIC * ATTENUATION * 1.6);
	}
}
