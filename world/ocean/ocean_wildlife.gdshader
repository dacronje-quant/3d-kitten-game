// Instanced rays, jellyfish and gulls keep their motion on the GPU.
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_back;
#include "res://world/critters/cornea.gdshaderinc"

uniform int motion : hint_enum("Ray", "Jellyfish", "Gull") = 0;
uniform float night_amount = 0.0;
varying float pulse;
varying float up;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	pulse = sin(TIME * 2.6 + phase);
	float span = abs(VERTEX.x);
	if (motion == 1) {
		VERTEX.xz *= 1.0 + pulse * 0.12;
		VERTEX.y *= 1.0 - pulse * 0.08;
		VERTEX.x += smoothstep(0.02, 0.6, -VERTEX.y) * 0.074 * sin(TIME * 2.6 + phase + VERTEX.y * 6.0);
	} else {
		float beat = TIME * INSTANCE_CUSTOM.y + phase;
		if (motion == 0) {
			float w = span / 1.62;
			VERTEX.y += sin(beat - span * 1.4) * 0.29 * w * w;
		} else {
			VERTEX.y += sin(beat) * 0.34 * max(span - 0.13, 0.0);
		}
	}
	up = NORMAL.y;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	float aa = clamp(length(fwidth(UV2)) * 0.44, 0.009, 0.16);
	if (UV.x >= 7.0) {
		float shine;
		ALBEDO = cornea(UV2, vec3(0.026, 0.16, 0.35), 1.0, aa, shine);
		EMISSION = vec3(shine);
	} else {
		vec3 ink = COLOR.rgb;
		if (motion == 0) {
			ink = mix(ink, vec3(0.67, 0.83, 0.94), 1.0 - smoothstep(-0.92, -0.28, up));
		} else if (motion == 1) {
			float edge = 1.0 - max(0.0, dot(NORMAL, VIEW));
			ink += vec3(0.18, 0.23, 0.26) * edge * edge;
			EMISSION = ink * mix(0.095, 1.8, night_amount) * (0.72 + 0.28 * pulse);
		}
		ALBEDO = ink * mix(0.65, 1.0, smoothstep(-0.91, 0.88, up));
	}
	ROUGHNESS = motion == 2 ? 0.79 : 0.43;
	SPECULAR = 0.24;
}
