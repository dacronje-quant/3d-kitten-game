// Silky golden hair (see HairMesh): fine strands, a sheen across them like on real hair,
// warm shade between the strands of a braid, and soft light that keeps running down it.
// COLOR.r = how deep in the braid, COLOR.g = which strand, TANGENT = along the strand,
// UV2 = metres along the braid and how much it goes with her head.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

#include "res://world/landmarks/golden_hair.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.80, 0.44, 0.10);
uniform vec3 gold_color : source_color = vec3(1.0, 0.76, 0.26);
uniform vec3 pale_color : source_color = vec3(1.0, 0.94, 0.62);
uniform float shimmer = 1.0;      // the light that always runs down it
uniform float wave_at = -100.0;   // a bright ring of light, so many metres along
uniform float wave = 0.0;
uniform float magic = 0.0;        // all of it aglow
uniform float night = 0.0;        // (it glows in the dark)

varying float v_far;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Noise that closes after `wrap` cells across (it goes round the strand).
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
	VERTEX = make_room(VERTEX, CUSTOM0, CAMERA_POSITION_WORLD, MODEL_MATRIX);
	VERTEX += sway(CUSTOM0.w > 0.0 ? CUSTOM0.y : VERTEX.y);
	if (UV2.y > 0.0) {
		VERTEX = mix(VERTEX, (head * vec4(VERTEX, 1.0)).xyz, UV2.y);
		NORMAL = normalize(mix(NORMAL, mat3(head) * NORMAL, UV2.y));
		TANGENT = normalize(mix(TANGENT, mat3(head) * TANGENT, UV2.y));
	}
	v_far = UV2.x;
}

void fragment() {
	float id = floor(COLOR.g * 8.0 + 0.5);
	vec2 at = vec2(UV.x, UV.y + id * 7.3);
	// The fine ones fade out where they would be smaller than a dot on the screen.
	float px = length(fwidth(vec2(UV.x * 40.0, UV.y * 2.0)));
	float coarse = streaks(at * vec2(12.0, 0.9), 12.0);
	float fine = mix(streaks(at * vec2(40.0, 1.7), 40.0), 0.5, smoothstep(0.35, 1.0, px));
	float hair = coarse * 0.5 + fine * 0.5;
	vec3 col = mix(deep_color, gold_color, smoothstep(0.12, 0.55, hair));
	col = mix(col, pale_color, smoothstep(0.5, 0.95, hair) * 0.75);
	float open = smoothstep(0.0, 1.0, COLOR.r);
	col *= mix(vec3(0.52, 0.33, 0.22), vec3(1.0), open);

	// The sheen lies across the strands.
	vec3 t = normalize(TANGENT + NORMAL * (hair - 0.5) * 0.35);
	vec3 light = normalize((VIEW_MATRIX * vec4(0.35, 0.8, 0.5, 0.0)).xyz);
	vec3 h = normalize(VIEW + light);
	float th = dot(t, h);
	float ring = sqrt(max(1.0 - th * th, 0.0));
	float lit = smoothstep(-0.1, 0.7, dot(NORMAL, h)) * open;
	float sheen = (pow(ring, 90.0) * 0.55 + pow(ring, 14.0) * 0.16) * lit;

	float run = pow(0.5 + 0.5 * cos(6.2831853 * (v_far * 0.145 - now * 0.2)), 26.0) * shimmer;
	float d = (v_far - wave_at) / 1.6;
	float ringlight = exp(-d * d) * wave;

	ALBEDO = col;
	ROUGHNESS = 0.46;
	SPECULAR = 0.45;
	RIM = 0.45;
	RIM_TINT = 0.6;
	EMISSION = col * (0.07 + night * 0.16 + run * 0.4 + ringlight * 1.3 + magic * 0.8) + pale_color * (sheen * mix(0.8, 0.45, night) + run * 0.10 + ringlight * 0.45 + magic * 0.18 * (0.4 + hair));
}
