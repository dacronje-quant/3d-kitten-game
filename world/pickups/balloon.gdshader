// A party balloon: the light shines through the skin, so it keeps its own happy colour
// in the shade too, a little deeper towards the edge, with a small soft shine on top.
shader_type spatial;
render_mode cull_back;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec3 col = srgb_to_linear(COLOR.rgb);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = col * 0.72;
	EMISSION = col * mix(0.42, 0.20, edge * edge);
	ROUGHNESS = 0.42;
	SPECULAR = 0.25;
}
