// The soft dark patch on the ground under a small critter (see Critter._make_shadow):
// darkest in the middle, fading out to nothing at the rim of its square.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const vec3 TINT = vec3(0.004, 0.006, 0.018);   // a deep blue-grey, in linear colour
const float STRENGTH = 0.85;

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = TINT;
	// (Blended in linear colour, so it takes a strong one to show on bright grass.)
	ALPHA = (1.0 - smoothstep(0.4, 1.0, r)) * STRENGTH;
}
