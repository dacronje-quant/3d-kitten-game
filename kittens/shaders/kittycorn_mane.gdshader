// A Kittycorn's mane and tail (see KittycornParts): silky pastel strands with a sheen across
// them like on real hair. It sways in the wind and streams behind her when she runs.
// COLOR = the lock's colour, TANGENT = along the strand, UV = round it and along it,
// UV2 = how loose it hangs (0 = tied to her head) and where in its sway it is.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

uniform vec3 blown = vec3(0.0);
global uniform float daylight;  // 1 by day, hardly any at night (see DayNight)

varying vec3 v_rest;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Noise that closes after `wrap` cells across (it goes round the lock).
float streaks(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash21(vec2(x0, i.y)), hash21(vec2(x1, i.y)), f.x),
			mix(hash21(vec2(x0, i.y + 1.0)), hash21(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	v_rest = CUSTOM0.xyz;
	float loose = UV2.x;
	float at = TIME * 1.5 + UV2.y * 2.2 - loose * 2.6;
	VERTEX += vec3(sin(at), 0.35 * sin(at * 1.3 + 1.0), cos(at * 0.83 + 0.6)) * 0.0065 * loose;
	VERTEX += blown * loose * loose * (0.8 + 0.2 * sin(TIME * 9.0 + UV2.y * 5.0 - loose * 4.0));
}

void fragment() {
	vec3 col = to_linear(COLOR.rgb);
	vec2 at = vec2(UV.x, UV.y + UV2.y * 7.3);
	// The fine ones fade out where they would be smaller than a dot on the screen.
	float px = length(fwidth(vec2(UV.x * 34.0, UV.y * 2.0)));
	float coarse = streaks(at * vec2(10.0, 0.45), 10.0);
	float fine = mix(streaks(at * vec2(34.0, 0.8), 34.0), 0.5, smoothstep(0.35, 1.0, px));
	float hair = coarse * 0.5 + fine * 0.5;
	col = mix(col * vec3(0.62, 0.56, 0.72), col, smoothstep(0.10, 0.55, hair));
	col = mix(col, mix(col, vec3(1.0), 0.38), smoothstep(0.55, 0.95, hair) * 0.45);

	vec3 t = normalize(TANGENT + NORMAL * (hair - 0.5) * 0.4);
	vec3 light = normalize((VIEW_MATRIX * vec4(0.35, 0.8, 0.5, 0.0)).xyz);
	vec3 h = normalize(VIEW + light);
	float th = dot(t, h);
	float ring = sqrt(max(1.0 - th * th, 0.0));
	float lit = smoothstep(-0.1, 0.7, dot(NORMAL, h));
	float sheen = (pow(ring, 80.0) * 0.20 + pow(ring, 12.0) * 0.02) * lit;

	// A star here and there.
	vec3 p = v_rest * 130.0;
	vec3 cell = floor(p);
	float r = fract(sin(dot(cell, vec3(127.1, 311.7, 74.7))) * 43758.5453);
	float star = step(0.955, r) * (1.0 - smoothstep(0.05, 0.22, length(fract(p) - 0.5)));
	star *= pow(0.5 + 0.5 * sin(TIME * 2.2 + r * 900.0), 4.0) * (1.0 - smoothstep(0.3, 0.8, length(fwidth(p))));

	// (Part of her colour is her own, as in kitten_coat.gdshaderinc.)
	ALBEDO = col * mix(vec3(1.0), vec3(0.78, 0.78, 0.72), daylight);
	ROUGHNESS = 0.5;
	SPECULAR = 0.25;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = col * vec3(0.42, 0.36, 0.18) * daylight + mix(col, vec3(1.0), 0.6) * sheen + vec3(1.0, 0.97, 1.0) * star * 2.2;
}
