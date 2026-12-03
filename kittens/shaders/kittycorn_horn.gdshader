// A Kittycorn's horn, hooves and lashes (see KittycornParts).
// COLOR = its colour, CUSTOM0 = rest position and what it is, CUSTOM1.x = how far up it
// (a lash: how far it goes down when she shuts her eyes).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

global uniform float daylight;             // 1 by day, hardly any at night (see DayNight)
uniform float glow = 0.0;                  // casting a spell
uniform bool tucked = false;               // no horn: it is under her hat
uniform float shut = 0.0;                  // her eyes: the lashes go down with the lids
uniform vec3 head_down = vec3(0.0);        // down along her face, as far as an eye is wide

varying vec3 v_rest;
varying float v_up;
varying flat int v_kind;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

void vertex() {
	v_rest = CUSTOM0.xyz;
	v_kind = int(CUSTOM0.w + 0.5);
	v_up = CUSTOM1.x;
	if (v_kind == 2) {
		VERTEX += head_down * shut * v_up;
	} else if (v_kind == 0 && tucked) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 col = to_linear(COLOR.rgb);
	vec3 p = v_rest * 330.0;
	// Glitter too fine for the screen would only flicker.
	float px = length(fwidth(p));
	if (v_kind == 0) {
		vec3 cell = floor(p);
		vec3 r = hash3(cell);
		vec3 at = fract(p) - 0.5;
		float grain = (1.0 - smoothstep(0.15, 0.5, length(at))) * (1.0 - smoothstep(0.4, 1.0, px));
		float tw = pow(0.5 + 0.5 * sin(TIME * (1.0 + r.y * 2.4) + r.x * 40.0), 6.0);
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float run = pow(0.5 + 0.5 * cos(6.2831853 * (v_up * 1.1 - TIME * 0.32)), 14.0);
		ALBEDO = col * (0.94 + 0.16 * grain);
		ROUGHNESS = 0.26;
		SPECULAR = 0.65;
		RIM = 0.5;
		RIM_TINT = 0.3;
		EMISSION = col * (0.16 + 0.30 * pow(1.0 - nv, 2.0) + 0.45 * run + glow * 1.5)
				+ mix(vec3(1.0), col, 0.25) * (grain * step(0.72, r.z) * (0.25 + 1.5 * tw) + glow * 0.5);
	} else if (v_kind == 1) {
		// (Part of it is their own colour, as in kitten_coat.gdshaderinc.)
		ALBEDO = col * mix(vec3(1.0), vec3(0.8, 0.8, 0.74), daylight);
		ROUGHNESS = 0.34;
		SPECULAR = 0.5;
		RIM = 0.4;
		RIM_TINT = 0.5;
		EMISSION = col * mix(vec3(0.08), vec3(0.40, 0.34, 0.20), daylight);
	} else {
		ALBEDO = col;
		ROUGHNESS = 0.6;
		SPECULAR = 0.2;
	}
}
