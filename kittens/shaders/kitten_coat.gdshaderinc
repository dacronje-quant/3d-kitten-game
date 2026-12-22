// Shared coat logic for the kitten fur base pass and fur shells.
// Patterns are evaluated in rest-pose space (CUSTOM0), so markings stay on the
// body while it animates. They never slide.

uniform int pattern = 0;          // KittenBreed.Pattern
uniform int skin = 0;             // KittenBreed.Skin
uniform vec3 base_color : source_color = vec3(0.93, 0.6, 0.3);
uniform vec3 secondary_color : source_color = vec3(0.55, 0.28, 0.1);
uniform vec3 white_color : source_color = vec3(0.98, 0.97, 0.95);
uniform vec3 inner_ear_color : source_color = vec3(0.96, 0.66, 0.68);
uniform vec3 pad_color : source_color = vec3(0.93, 0.58, 0.63);
uniform vec3 mouth_color : source_color = vec3(0.3, 0.14, 0.14);
uniform vec3 skin_color : source_color = vec3(0.55, 1.0, 0.75);
uniform float white_amount = 0.0;
uniform float white_patchiness = 0.0;
uniform float white_gloves = 0.0;
uniform float pattern_scale = 1.0;
uniform float pattern_contrast = 0.85;
uniform float belly_lighten = 0.3;
uniform float skin_intensity = 1.0;
uniform vec3 seed_offset = vec3(0.0);
uniform float mouth_open = 0.0;
uniform float fur_length = 0.01;     // metres
uniform float fur_density = 1.0;
uniform float fur_gravity = 0.35;
global uniform float daylight;       // 1 by day, hardly any at night (see DayNight)
uniform float kittycorn = 0.0;       // 1 = a rainbow heart on her brow and rosy cheeks
uniform float root_shade = 0.62;     // darkening at the fur roots (1.0 when there are no shells)
uniform vec4 eye_at = vec4(0.45, 0.29, 0.24, 0.24);  // the rim of her eye in face coordinates: middle and radii

varying vec3 v_rest;
varying vec4 v_mask;
varying vec4 v_low;                  // the slow noises, see kitten_low()
varying flat int v_region;

float k_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.71, 0.113));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec3 k_hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

float k_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(k_hash(i), k_hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(k_hash(i + vec3(0.0, 1.0, 0.0)), k_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(k_hash(i + vec3(0.0, 0.0, 1.0)), k_hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(k_hash(i + vec3(0.0, 1.0, 1.0)), k_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float k_fbm(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		s += a * k_noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s / 0.875;
}

// The slow noises of the coat: (soft value changes, stripe warp, tortie blotches, white
// patches). They change over centimetres, and her vertices are closer together than that, so
// they are worked out per vertex. (Per pixel, on every layer of the fur, they were most of
// the work of drawing her.)
vec4 kitten_low(vec3 P) {
	vec3 Q = P * pattern_scale + seed_offset;
	vec4 n = vec4(0.5);
	n.x = k_fbm(Q * 16.0);
	if (pattern == 1 || pattern == 2) {
		n.y = k_fbm(Q * 7.0);
	} else if (pattern == 3) {
		n.z = k_fbm(Q * 6.5 + vec3(3.1, 1.7, 8.3));
	}
	if (white_amount > 0.001 && white_patchiness > 0.001) {
		n.w = k_fbm(Q * 4.5 + vec3(7.7, 2.2, 5.1));
	}
	return n;
}

// Down between the hairs less light gets in, and what does has been from hair to hair: the
// colour gets deeper there, not just darker. `k` = root_shade.
vec3 fur_root(vec3 c, float k) {
	return mix(c, vec3(1.0), k) * mix(0.70, 1.0, k);
}

// How the sun falls on fur (both fur shaders call this from light()). It goes round her
// softly, since hair stands up from the skin; it shines through the tips on the far side;
// and along her outline there is a bright downy edge. Her own shadow on herself ends softly
// too: sharp, it would fall between the hairs as white and blue specks.
vec3 fur_light(vec3 n, vec3 v, vec3 l, vec3 light, float att, float tip) {
	float nl = dot(n, l);
	float soft = clamp((nl + 0.5) / 1.5, 0.0, 1.0);
	att = mix(att, 1.0, 0.55 * (1.0 - smoothstep(-0.25, 0.35, nl)));
	float down = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	down *= down * down;
	return light * (att * (soft * soft * 0.94 + 0.06 + down * (0.16 + 0.24 * tip) * (0.35 + 0.65 * soft)));
}

float k_voronoi(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = k_hash3(i + g);
				d = min(d, length(g + o - f));
			}
		}
	}
	return d;
}

vec3 k_hsv(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

float k_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Tabby stripes along a per-part coordinate (metres) with organic warping.
float k_stripes(float coord, vec3 q, float width) {
	float warp = (v_low.y - 0.5) * 2.2;
	float s = sin(coord * 210.0 * pattern_scale + warp * 2.6) * 0.5 + 0.5;
	float grain = (k_noise(q * 60.0) - 0.5) * 0.25;
	return smoothstep(1.0 - width - 0.08, 1.0 - width + 0.08, s + grain);
}

// Face markings in face space (head radii, origin under the nose).
// Returns x = mouth line mask, y = open-mouth mask, z = tongue mask.
vec3 kitten_face(vec2 f, float front, float open) {
	if (front < 0.5) {
		return vec3(0.0);
	}
	float d = k_seg(f, vec2(0.0, 0.0), vec2(0.0, -0.085));
	vec2 a = f - vec2(0.065, -0.085);
	vec2 b = f - vec2(-0.065, -0.085);
	float arc1 = abs(length(a) - 0.065) + max(a.y, 0.0) * 4.0;
	float arc2 = abs(length(b) - 0.065) + max(b.y, 0.0) * 4.0;
	d = min(d, min(arc1, arc2));
	float w = 0.016;
	float line = 1.0 - smoothstep(w * 0.5, w, d);
	vec2 mo = (f - vec2(0.0, -0.13 - 0.04 * open)) / vec2(0.07 + 0.025 * open, 0.03 + 0.085 * open);
	float mouth = (1.0 - smoothstep(0.85, 1.0, length(mo))) * step(0.03, open);
	float tongue = mouth * smoothstep(0.0, -0.5, mo.y);
	return vec3(line * (1.0 - mouth), mouth, tongue);
}

// Toe beans on the underside of a paw (d = paw direction xz).
float k_beans(vec2 d) {
	float m = 1.0 - smoothstep(0.26, 0.32, length((d - vec2(0.0, -0.2)) / vec2(1.15, 0.85)));
	m = max(m, 1.0 - smoothstep(0.13, 0.17, length(d - vec2(0.43, 0.25))));
	m = max(m, 1.0 - smoothstep(0.13, 0.17, length(d - vec2(-0.43, 0.25))));
	m = max(m, 1.0 - smoothstep(0.13, 0.17, length(d - vec2(0.15, 0.5))));
	m = max(m, 1.0 - smoothstep(0.13, 0.17, length(d - vec2(-0.15, 0.5))));
	return m;
}

// A heart that stands on (0, 0) and is about 1.1 high: below 0 inside it.
float k_heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.35355;
	}
	vec2 q = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(q, q))) * sign(p.x - p.y);
}

void kittycorn_marks(vec2 f, float front, float fur, inout vec3 c, inout vec3 glow) {
	if (front < 0.0) {
		return;
	}
	// Rosy cheeks.
	vec2 ck = (vec2(abs(f.x), f.y) - vec2(0.70, 0.0)) / vec2(0.27, 0.19);
	c = mix(c, vec3(1.0, 0.33, 0.50), 0.62 * exp(-dot(ck, ck)));
	// Soft little brows.
	vec2 br = vec2(abs(f.x) - 0.50, f.y - 0.88);
	float arc = abs(br.y + br.x * br.x * 2.2 - 0.02 + br.x * 0.12);
	c = mix(c, c * vec3(0.42, 0.34, 0.5), (1.0 - smoothstep(0.012, 0.034, arc)) * (1.0 - smoothstep(0.09, 0.16, abs(br.x))));
	// The rainbow heart: red on top, violet at its point, in bands like little wings.
	vec2 h = (f - vec2(0.0, 0.51)) / 0.48;
	float d = k_heart(h) + (fur - 0.5) * 0.07;
	float in_heart = 1.0 - smoothstep(-0.02, 0.025, d);
	if (in_heart > 0.0) {
		float s = clamp((h.y - 0.42 * abs(h.x)) / 0.88 + (fur - 0.5) * 0.16, 0.0, 1.0);
		vec3 rb = k_hsv(vec3(0.80 * (1.0 - s), 0.66, 1.0));
		rb = pow(rb, vec3(1.7));
		c = mix(c, rb, in_heart);
		glow = mix(glow, rb * 0.16, in_heart);
	}
}

void kitten_coat(vec3 P, vec4 m, int region, vec4 col, vec2 uv, vec2 uv2, float h, float time,
		out vec3 albedo, out vec3 emission, out float rough, out float metal) {
	vec3 Q = P * pattern_scale + seed_offset;
	float under = m.x;
	float pt = m.y;
	float sc = m.w;
	float presence = col.r;
	float dorsal = col.g;
	float ao = col.b;
	float tip = col.a;
	float vr = v_low.x;

	vec3 c = base_color * (0.9 + 0.2 * vr);
	c = mix(c, c * 0.8, dorsal * 0.45);
	vec3 pale = mix(base_color, vec3(1.0, 0.97, 0.9), 0.45);
	c = mix(c, pale * (0.95 + 0.1 * vr), smoothstep(0.4, 0.95, under) * belly_lighten);

	if (pattern == 1) {
		// Mackerel tabby: stripes, a dorsal line and a dark tail tip.
		float st = k_stripes(sc, Q, 0.42) * presence;
		st = max(st, dorsal * 0.85 * presence);
		st = max(st, tip);
		c = mix(c, secondary_color * (0.85 + 0.3 * vr), st * pattern_contrast);
	} else if (pattern == 2) {
		// Spotted / rosettes with barred legs and a ringed tail.
		float v = k_voronoi(Q * vec3(32.0, 36.0, 26.0));
		float spot = 1.0 - smoothstep(0.3, 0.4, v + (vr - 0.5) * 0.25);
		float core = 1.0 - smoothstep(0.12, 0.22, v);
		float limbs = (region == 2 || region == 3 || region == 4) ? k_stripes(sc, Q, 0.4) : 0.0;
		float s = max(spot * max(presence, 0.5), max(limbs * presence, tip));
		s = max(s, dorsal * 0.6 * presence);
		vec3 dark = secondary_color * (0.85 + 0.3 * vr);
		vec3 rosette = mix(dark, c * 0.85, core * 0.75);
		c = mix(c, rosette, s * pattern_contrast);
	} else if (pattern == 3) {
		// Tortoiseshell blotches with fine brindling.
		float n = v_low.z + (k_noise(Q * 40.0) - 0.5) * 0.18;
		float bl = smoothstep(0.47, 0.53, n);
		c = mix(c, secondary_color * (0.85 + 0.3 * vr), bl * mix(1.0, pattern_contrast, 0.5));
	} else if (pattern == 4) {
		// Colourpoint (Siamese, Ragdoll): darker face, ears, legs and tail.
		float p = smoothstep(0.12, 0.92, pt + (vr - 0.5) * 0.30 + (k_noise(Q * 60.0) - 0.5) * 0.12);
		c = mix(c, mix(c, secondary_color, 0.3), dorsal * 0.5);
		c = mix(c, secondary_color * (0.9 + 0.2 * vr), p * pattern_contrast);
	}

	if (region == 1 && uv2.x > 0.0) {
		// Round her eyes: a pale ring and a line like make-up on a tabby, and on every cat a
		// thin dark rim that sets the eye in.
		vec2 e = (vec2(abs(uv.x), uv.y) - eye_at.xy) / eye_at.zw;
		float ed = length(e);
		if (pattern == 1 || pattern == 2) {
			vec3 cream = mix(base_color * 1.1, vec3(1.0, 0.92, 0.78), 0.42);
			c = mix(c, cream, 0.6 * (1.0 - smoothstep(1.2, 1.62, ed)));
			float line = k_seg(e, vec2(1.02, -0.06), vec2(2.35, -0.60));
			c = mix(c, secondary_color * 0.85, pattern_contrast * (1.0 - smoothstep(0.06, 0.15, line)));
		}
		c = mix(c, c * vec3(0.30, 0.24, 0.22), 1.0 - smoothstep(1.02, 1.17, ed));
	}

	if (white_amount > 0.001) {
		// (With a slightly ragged edge, as fur has.)
		float wf = under + white_patchiness * (v_low.w - 0.5) * 1.8 + (k_noise(Q * 70.0) - 0.5) * 0.06;
		float t = 1.03 - white_amount * 1.15;
		float w = smoothstep(t - 0.035, t + 0.035, wf);
		c = mix(c, white_color * (0.96 + 0.06 * vr), w);
	}

	if (white_gloves > 0.001) {
		// Gloves: white paws plus a band up each leg (uv.y runs 0 at the shoulder to 1 at the paw).
		// Rear legs get laces up the back (uv.x is the angle around the leg; sin < 0 faces backwards).
		float g = 0.0;
		if (region == 6) {
			g = 1.0;
		} else if (region == 2 || region == 3) {
			float lace = (region == 3) ? max(0.0, -sin(uv.x * 6.2831853)) * 0.4 : 0.0;
			float edge = 1.0 - white_gloves * (0.42 + lace) + (k_noise(Q * 30.0) - 0.5) * 0.05;
			g = smoothstep(edge - 0.02, edge + 0.02, uv.y);
		}
		c = mix(c, white_color * (0.96 + 0.06 * vr), g);
	}

	if (region == 5) {
		vec3 inner = (h > 0.0) ? mix(c, mix(white_color * 0.95, inner_ear_color, kittycorn), 0.55 + 0.3 * kittycorn) : inner_ear_color;
		c = mix(c, inner, uv2.x);
	}
	if (region == 6 && uv2.y > 0.01) {
		c = mix(c, pad_color, k_beans(uv) * uv2.y * step(h, 0.0));
	}

	float shade = mix(0.55, 1.0, ao);
	albedo = c * shade;
	emission = vec3(0.0);
	rough = 0.88;
	metal = 0.0;

	if (skin == 1) {
		// Galaxy: drifting nebula and twinkling stars.
		float neb = k_fbm(P * 9.0 + vec3(0.0, time * 0.03, 0.0));
		vec3 g = mix(vec3(0.02, 0.015, 0.07), vec3(0.24, 0.07, 0.42), smoothstep(0.35, 0.75, neb));
		g = mix(g, vec3(0.05, 0.25, 0.6), smoothstep(0.58, 0.8, k_fbm(P * 5.0 + vec3(4.0))));
		g = mix(g, vec3(0.75, 0.25, 0.6), smoothstep(0.7, 0.85, k_fbm(P * 7.0 + vec3(9.0))) * 0.6);
		vec3 sp = P * 70.0;
		float rnd = k_hash(floor(sp));
		float star = step(0.94, rnd) * (1.0 - smoothstep(0.08, 0.3, length(fract(sp) - 0.5)));
		star *= 0.6 + 0.4 * sin(time * 3.0 + rnd * 40.0);
		albedo = g * shade;
		emission = g * 0.18 * skin_intensity + vec3(1.0, 0.95, 1.0) * star * 4.0 * skin_intensity;
		rough = 0.55;
	} else if (skin == 2) {
		// Rainbow: soft pastel bands that slowly flow.
		float hue = fract(P.z * 2.2 + P.y * 1.6 + time * 0.08);
		vec3 r = k_hsv(vec3(hue, 0.5, 1.0));
		albedo = r * shade;
		emission = r * 0.12 * skin_intensity;
	} else if (skin == 3) {
		// Golden: metallic with glints.
		vec3 gold = vec3(1.0, 0.76, 0.33) * (0.85 + 0.3 * vr);
		albedo = gold * shade;
		metal = 0.85;
		rough = 0.3;
		float glint = step(0.985, k_hash(floor(P * 140.0 + vec3(floor(time * 4.0)))));
		emission = vec3(1.0, 0.85, 0.5) * glint * 1.5 * skin_intensity;
	} else if (skin == 4) {
		// Glow in the dark: natural coat with glowing markings.
		float g = 0.35 + 0.65 * smoothstep(0.35, 0.7, k_fbm(P * 12.0 + vec3(time * 0.1)));
		emission = skin_color * g * 1.4 * skin_intensity * (0.6 + 0.4 * sin(time * 1.5) * 0.5 + 0.2);
	} else if (skin == 5) {
		// Candy: pastel swirl stripes.
		float band = sin((P.x + P.y * 0.6 + P.z * 0.8) * 95.0 + k_fbm(P * 10.0) * 3.0) * 0.5 + 0.5;
		vec3 cc = mix(vec3(1.0, 0.62, 0.8), vec3(0.62, 0.98, 0.84), smoothstep(0.35, 0.65, band));
		cc = mix(cc, vec3(1.0, 0.95, 0.6), smoothstep(0.62, 0.78, k_fbm(P * 8.0)));
		albedo = cc * shade;
		emission = cc * 0.08 * skin_intensity;
		rough = 0.45;
	} else if (skin == 6) {
		// Snowflake: icy coat with sparkling frost.
		vec3 ice = mix(vec3(0.88, 0.94, 1.0), vec3(0.62, 0.8, 1.0), k_fbm(P * 10.0));
		vec3 fp = P * 120.0;
		float r = k_hash(floor(fp));
		float flake = step(0.97, r) * (1.0 - smoothstep(0.1, 0.4, length(fract(fp) - 0.5)));
		flake *= 0.5 + 0.5 * sin(time * 2.0 + r * 30.0);
		albedo = ice * shade;
		emission = vec3(0.8, 0.9, 1.0) * flake * 2.0 * skin_intensity + ice * 0.05;
		rough = 0.5;
	} else if (skin == 7) {
		// Magic sparkle: natural coat with twinkling glitter.
		vec3 gp = P * 150.0;
		float r = k_hash(floor(gp) + vec3(floor(time * 5.0)));
		float glit = step(0.975, r) * (1.0 - smoothstep(0.1, 0.4, length(fract(gp) - 0.5)));
		emission = mix(vec3(1.0, 0.5, 0.9), skin_color, k_hash(floor(gp))) * glit * 2.5 * skin_intensity;
	}
	if (kittycorn > 0.5 && region == 1) {
		kittycorn_marks(uv, uv2.x, k_noise(P * vec3(420.0, 150.0, 300.0)), albedo, emission);
	}
	if (kittycorn > 0.5 && (skin == 0 || skin == 7)) {
		// In the blue shade of the sky lilac would turn a dark violet. So part of her colour is
		// her own: as if there was some sunshine in her fur.
		emission += albedo * vec3(0.46, 0.38, 0.16) * daylight;
		albedo *= mix(vec3(1.0), vec3(0.75, 0.75, 0.68), daylight);
	}
}
