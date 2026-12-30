// A far island standing on its head in the sea (see DistantIsland): the same meshes again,
// flipped at the waterline and drawn over the ocean. The ripples break it up, and it is only
// there far out, where the water is seen flat enough to mirror anything.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled, depth_test_disabled;

global uniform vec3 light_dir;
global uniform vec3 light_tint;
uniform sampler2D ripple_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float strength = 0.62;
uniform float sea_level = 0.0;
uniform vec3 sky_light : source_color = vec3(0.76, 0.87, 0.99);   // (DayNight: the colour of the horizon)

varying vec3 v_world;
varying vec3 v_normal;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (The true way up: the flipped one is only where it is drawn.)
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz * vec3(1.0, -1.0, 1.0);
	// Swells sway it from side to side, more the further down it reaches.
	float down = max(sea_level - w.y, 0.0);
	vec3 off = w - CAMERA_POSITION_WORLD;
	vec2 across = normalize(vec2(-off.z, off.x));
	float sway = (sin(down * 0.55 + TIME * 1.3) + 0.6 * sin(down * 1.23 - TIME * 1.9)) * min(down * 0.05, 0.7);
	w.xz += across * sway;
	v_world = w;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}

void fragment() {
	vec3 to = v_world - CAMERA_POSITION_WORLD;
	float cam_h = CAMERA_POSITION_WORLD.y - sea_level;
	float down = sea_level - v_world.y;
	// Where the look meets the water.
	float t = cam_h / max(cam_h + down, 0.01);
	vec2 hit = CAMERA_POSITION_WORLD.xz + to.xz * t;
	float far = length(to.xz) * t;
	float flat_k = 1.0 - smoothstep(0.05, 0.34, cam_h / max(length(vec2(far, cam_h)), 0.01));
	vec2 r = texture(ripple_tex, hit * 0.045 + vec2(TIME * 0.021, TIME * 0.013)).rg
		+ texture(ripple_tex, hit * 0.115 + vec2(-TIME * 0.029, TIME * 0.023)).rg - 1.0;
	float broken = smoothstep(-0.42, 0.22, r.x + r.y);
	vec3 n = normalize(v_normal);
	float sun = max(dot(n, light_dir) * 0.6 + 0.4, 0.0);
	ALBEDO = srgb_to_linear(COLOR.rgb) * (sky_light * 0.5 + light_tint * sun * 0.55);
	// Only where the water is deep: whatever stands in front of it hides it, and it fades out
	// over the shallows just as the sea's own colours do (see ocean.gdshader).
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float water_z = -(VIEW_MATRIX * vec4(hit.x, sea_level, hit.y, 1.0)).z;
	float deep = smoothstep(4.0, 9.0, -back.z / back.w - water_z);
	ALPHA = strength * flat_k * broken * deep * smoothstep(5.0, 22.0, far) * exp(-max(down, 0.0) * 0.016) * smoothstep(0.0, 0.4, down);
}
