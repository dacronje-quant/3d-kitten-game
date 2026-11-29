shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec3 whisker_color : source_color = vec3(0.97, 0.97, 0.95);

void fragment() {
	ALBEDO = whisker_color * mix(0.8, 1.0, UV.x);
	ROUGHNESS = 0.45;
	SPECULAR = 0.6;
}
