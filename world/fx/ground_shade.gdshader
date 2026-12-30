// The soft dark patches where trees, bushes, rocks and lamps meet the ground (GroundShade).
// COLOR.a = how dark: full in the middle of a patch, nothing at its rim.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

void fragment() {
	float a = COLOR.a;
	ALBEDO = vec3(0.012, 0.022, 0.03);
	ALPHA = a * a * (3.0 - 2.0 * a) * 0.40 * (1.0 - smoothstep(45.0, 75.0, length(VERTEX)));
}
