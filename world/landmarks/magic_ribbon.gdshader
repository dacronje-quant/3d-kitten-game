// Kittycorn's magic: seven ribbons of rainbow light (see KittycornMagic).
// UV = along a ribbon and across it (-1 to 1), UV2.x = which one, COLOR = its colour.
// kind 0: they whirl round a cat. kind 1: they fly from the tip of a horn to it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;

uniform int kind = 0;
uniform float grow = 0.0;      // how much of it is there
uniform float fade = 1.0;
uniform float wide = 1.0;      // how far out they whirl
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(0.0, 1.0, 0.0);

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	float u = UV.x;
	float k = UV2.x;
	if (kind == 0) {
		float t = u * grow;
		float a = 6.2831853 * (k + t * 1.25) - TIME * 7.0;
		float y = (u - 0.5) * 2.0;
		float r = wide * (0.35 + 0.65 * sqrt(max(1.0 - y * y, 0.0))) * (0.85 + 0.15 * sin(k * 40.0 + TIME * 3.0));
		VERTEX = vec3(cos(a) * r, y * 1.05 * grow + 0.12 * sin(a * 2.0 + k * 9.0), sin(a) * r);
		VERTEX.y += UV.y * 0.12 * sin(3.14159 * u);
	} else {
		float t = u * grow;
		vec3 p = mix(from, to, t);
		float arch = 4.0 * t * (1.0 - t);
		p.y += 0.55 * arch;
		float a = 6.2831853 * (k + t * 1.6) - TIME * 9.0;
		vec3 go = normalize(to - from);
		vec3 side = normalize(cross(go, vec3(0.0, 1.0, 0.0)));
		p += (side * cos(a) + vec3(0.0, 1.0, 0.0) * sin(a)) * (0.02 + 0.22 * t);
		VERTEX = p + vec3(0.0, UV.y * (0.025 + 0.06 * t), 0.0);
	}
}

void fragment() {
	float edge = 1.0 - UV.y * UV.y;
	float ends = smoothstep(0.0, 0.12, UV.x) * (kind == 0 ? 1.0 - smoothstep(0.8, 1.0, UV.x) : 1.0 - 0.6 * smoothstep(0.7, 1.0, UV.x));
	float run = 0.5 + 0.5 * sin(UV.x * 26.0 - TIME * 14.0 + UV2.x * 30.0);
	ALBEDO = to_linear(COLOR.rgb) * (1.0 + 0.45 * run) + vec3(0.14) * pow(edge, 6.0);
	ALPHA = clamp(edge * 1.4, 0.0, 1.0) * ends * fade * smoothstep(0.0, 0.1, grow) * 0.92;
}
