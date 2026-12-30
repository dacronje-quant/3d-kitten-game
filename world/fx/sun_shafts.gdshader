// Shafts of light that slant down through the treetops (see GroundShade.shafts). Each is one
// tall strip along the light, turned towards the camera. They follow the sun by themselves:
// golden and long at sunset, barely there by moonlight.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec3 light_dir;
global uniform vec3 light_tint;
uniform float strength = 0.42;

varying float v_k;

void vertex() {
	// x = -0.5..0.5 across, y = 0 (ground) .. 1 (treetop); custom: length, width, phase.
	vec3 root = MODEL_MATRIX[3].xyz;
	// (Stood up a little: with the sun on the horizon they would lie along the ground.)
	vec3 axis = normalize(light_dir + vec3(0.0, 0.75, 0.0));
	vec3 mid = root + axis * INSTANCE_CUSTOM.x * 0.5;
	vec3 look = CAMERA_POSITION_WORLD - mid;
	float away = length(look);
	look /= max(away, 0.01);
	vec3 side = cross(axis, look);
	float edge_on = length(side);
	side /= max(edge_on, 0.01);
	float wide = INSTANCE_CUSTOM.y * mix(0.7, 1.5, 1.0 - UV.y);
	vec3 w = root + axis * (UV.y * INSTANCE_CUSTOM.x) + side * ((UV.x - 0.5) * wide);
	// Seen best towards the sun; none right in front of the camera, none far off, none end-on.
	float to_sun = max(dot(-look, light_dir), 0.0);
	float breathe = 0.72 + 0.28 * sin(TIME * 0.35 + INSTANCE_CUSTOM.z * 6.28);
	v_k = (0.30 + 0.70 * to_sun * to_sun) * breathe
		* smoothstep(4.0, 10.0, away) * (1.0 - smoothstep(48.0, 72.0, away)) * smoothstep(0.15, 0.5, edge_on);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float across = 1.0 - x * x * (3.0 - 2.0 * x);
	float along = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.6, 1.0, UV.y));
	ALBEDO = light_tint * vec3(1.0, 0.93, 0.74);
	ALPHA = across * along * v_k * strength;
}
