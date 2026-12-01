// GPU spin & bob shader for FishCoin and GoldenYarn pickups.
// Eliminates per-frame GDScript _process() across all idle pickups.
shader_type spatial;
render_mode cull_back;

uniform float spin_speed = 2.4;
uniform float bob_speed = 2.6;
uniform float bob_amp = 0.08;
uniform float metallic_val = 0.6;
uniform float roughness_val = 0.3;
uniform vec3 emission_col : source_color = vec3(1.0, 0.72, 0.2);
uniform float emission_energy = 0.35;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float ph = fract(sin(dot(origin, vec3(12.9898, 78.233, 37.719))) * 43758.5453) * 6.283185;
	float a = TIME * spin_speed + ph;
	float c = cos(a);
	float s = sin(a);
	VERTEX.xz = vec2(VERTEX.x * c + VERTEX.z * s, -VERTEX.x * s + VERTEX.z * c);
	NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, -NORMAL.x * s + NORMAL.z * c);
	VERTEX.y += sin(TIME * bob_speed + ph) * bob_amp;
}

void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	METALLIC = metallic_val;
	ROUGHNESS = roughness_val;
	EMISSION = emission_col * emission_energy;
}
