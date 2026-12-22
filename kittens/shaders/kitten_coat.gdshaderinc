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
uniform vec3 socket = vec3(0.46, 0.06, 0.285); // eye centre and radius, in units of head radius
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

varying vec3 v_rest;
varying vec4 v_mask;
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
	float warp = (k_fbm(q * 7.0) - 0.5) * 2.2;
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
	float d = k_seg(f, vec2(0.0, 0.05), vec2(0.0, -0.08));
	vec2 a = vec2(abs(f.x) - 0.091, f.y + 0.018);
	float arc = abs(length(a) - 0.111);
	d = min(d, max(arc, max(a.y + 0.046, abs(a.x) - 0.099)));
	float line = 1.0 - smoothstep(0.007, 0.021, d);
	vec2 mo = (f - vec2(0.0, -0.12 - 0.045 * open)) / vec2(0.09 + 0.033 * open, 0.035 + 0.098 * open);
	float mouth = (1.0 - smoothstep(0.88, 1.0, length(mo))) * smoothstep(0.0, 0.12, open);
	float tongue = mouth * (1.0 - smoothstep(0.78, 0.91, length(mo - vec2(0.0, -0.94))));
	return vec3(line * (1.0 - mouth), mouth, tongue);
}

// The forehead M grows into crown stripes. The temples and cheeks have
// shorter tapered strokes that stop outside the eye sockets.
float tabby_mask(vec2 f, float grain) {
	float x = abs(f.x);
	float y = f.y;
	float crown = smoothstep(0.26, 0.80, y);
	float width = 0.025 + 0.075 * crown;
	float line = abs(x - 0.155 - 0.15 * crown);
	line = min(line, abs(x - 0.43 - 0.26 * crown) + 0.015 + max(0.5 - y, 0.0));
	line = min(line, abs(x - 0.032 * crown) + 0.034 + max(0.47 - y, 0.0));
	line = min(line, k_seg(vec2(x, y), vec2(0, 0.25), vec2(0.163, 0.48)) - 0.008);
	float brow = (1.0 - smoothstep(width - 0.018, width + 0.022, line + grain)) * smoothstep(0.21, 0.32, y);
	float sweep = smoothstep(0.62, 1.12, x);
	float cheek = abs(y + 0.145 - 0.28 * sweep);
	cheek = min(cheek, abs(y + 0.30 - 0.17 * sweep) + 0.018);
	cheek = min(cheek, abs(y - 0.185 - 0.24 * sweep) + max(0.83 - x, 0.0));
	float temple = 1.0 - smoothstep(-0.02, 0.025, cheek + grain - 0.086 * sweep - 0.015);
	return max(brow, temple * smoothstep(0.68, 0.89, x));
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
	float vr = k_fbm(Q * 16.0);

	vec3 c = base_color * (0.9 + 0.2 * vr);
	c = mix(c, c * 0.8, dorsal * 0.45);
	vec3 pale = mix(base_color, vec3(1.0, 0.97, 0.9), 0.45);
	c = mix(c, pale * (0.95 + 0.1 * vr), smoothstep(0.4, 0.95, under) * belly_lighten);

	if (pattern == 1) {
		// Mackerel tabby: stripes, a dorsal line and a dark tail tip.
		float st = 0.0;
		if (region == 1) {
			float front = smoothstep(-0.6, 0.13, uv2.x);
			float face = tabby_mask(vec2(uv.x, uv2.y), (vr - 0.5) * 0.064);
			st = mix(k_stripes(sc, Q, 0.29) * presence, face, front);
		} else if (region == 4) {
			st = smoothstep(0.11, 0.38, -cos(uv.y * 31.4 * pattern_scale + vr * 0.84));
		} else if (region == 0 || region == 7 || region == 2 || region == 3) {
			// Continue the flank stripes up over the shoulder, then turn into leg bars.
			float wave = 0.9 * sin(P.z * 53.0 + P.y * 26.0) + (vr - 0.5) * 3.5;
			float phase = cos((P.z - 0.22 * P.y) * 131.0 * pattern_scale + wave);
			if (region == 2 || region == 3) {
				float bars = k_stripes(sc + 0.1 * P.z, Q, 0.31);
				st = mix(smoothstep(0.4, 0.74, phase), bars, smoothstep(0.19, 0.42, uv.y));
				st *= (1.0 - smoothstep(0.45, 0.86, uv.y)) * 0.73;
			} else {
				st = smoothstep(0.17, 0.48, phase - under * 1.35) * presence;
			}
		}
		st = max(st, dorsal * 0.85 * presence);
		st = max(st, tip);
		c = mix(c, secondary_color * (0.85 + 0.3 * vr), st * pattern_contrast);
	} else if (pattern == 2) {
		// Spotted / rosettes with barred legs and a ringed tail.
		// Irregular open rosettes on the saddle. Keep spots off the paws and tail.
		vec3 warped = Q * vec3(33.0, 38.0, 25.0) + vec3(0.86, 0.38, -0.52) * vr;
		float v = (region == 4 || region == 6) ? 1.0 : k_voronoi(warped);
		float spot = 1.0 - smoothstep(0.3, 0.4, v + (vr - 0.5) * 0.25);
		float core = 1.0 - smoothstep(0.11, 0.24, v + 0.38 * (vr - 0.5));
		float limbs = (region == 2 || region == 3 || region == 4) ? k_stripes(sc, Q, 0.4) : 0.0;
		float s = spot * presence;
		if (region == 2 || region == 3) {
			float bar = smoothstep(0.12, 0.41, uv.y);
			s = mix(s, limbs * presence * (1.0 - smoothstep(0.63, 0.89, uv.y)), bar);
			core *= 1.0 - bar;
		} else if (region == 4) {
			s = max(limbs, tip);
			core = 0.0;
		}
		if (region == 1) {
			s = mix(s, tabby_mask(vec2(uv.x, uv2.y), (vr - 0.5) * 0.09), smoothstep(-0.35, 0.42, uv2.x));
		}
		s = max(s, dorsal * 0.6 * presence);
		vec3 dark = secondary_color * (0.85 + 0.3 * vr);
		vec3 rosette = mix(dark, c * vec3(0.83, 0.60, 0.53), core * 0.82);
		c = mix(c, rosette, s * pattern_contrast);
	} else if (pattern == 3) {
		// Tortoiseshell blotches with fine brindling.
		float n = k_fbm(Q * 6.5 + vec3(3.1, 1.7, 8.3)) + (k_noise(Q * 40.0) - 0.5) * 0.18;
		float bl = smoothstep(0.47, 0.53, n);
		c = mix(c, secondary_color * (0.85 + 0.3 * vr), bl * mix(1.0, pattern_contrast, 0.5));
	} else if (pattern == 4) {
		// Colourpoint (Siamese, Ragdoll): darker face, ears, legs and tail.
		float p = smoothstep(0.2, 0.85, pt + (vr - 0.5) * 0.2);
		c = mix(c, mix(c, secondary_color, 0.3), dorsal * 0.5);
		c = mix(c, secondary_color * (0.9 + 0.2 * vr), p * pattern_contrast);
	}

	if (white_amount > 0.001) {
		float wf = under + white_patchiness * (k_fbm(Q * 4.5 + vec3(7.7, 2.2, 5.1)) - 0.5) * 1.8;
		float t = 1.03 - white_amount * 1.15;
		// (On the big round head a soft edge would smear out into a smudge.)
		float soft = region == 1 ? 0.012 : 0.035;
		float w = smoothstep(t - soft, t + soft, wf + (region == 1 ? (vr - 0.5) * 0.03 : 0.0));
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

	if (region == 1 && uv2.x > 0.0) {
		float x = abs(uv.x);
		float y = uv2.y;
		// Fit shading to the actual eye size, including the maker's custom faces.
		vec2 axis = (vec2(x, y * 0.96) - socket.xy) / socket.z;
		float rim = length(axis * vec2(1.0, 1.11));
		float brow = (1.0 - smoothstep(1.02, 1.58, rim)) * smoothstep(0.49, 1.26, axis.y);
		float warmth = clamp(belly_lighten * 2.25, 0.0, 1.0);
		if (pattern == 4) {
			warmth *= 1.0 - 0.84 * pattern_contrast;
		}
		if (kittycorn < 0.5) {
			c = mix(c, white_color, 0.42 * brow * warmth);
			float blush = length((vec2(x, y) - vec2(0.58, -0.235)) * vec2(0.62, 1.2));
			c = mix(c, vec3(1.0, 0.22, 0.085), 0.32 * warmth * (1.0 - smoothstep(0.02, 0.18, blush)));
		}
		c *= 0.35 + 0.65 * smoothstep(0.80, 1.18, rim);
		// Keep solid black, colourpoint masks and white patches true to the breed.
		vec2 pad = vec2((x - 0.155) * 0.85, uv.y + 0.049);
		float bib = length(pad) + 0.072 * (vr - 0.5) - 0.48 * max(-uv.y - 0.08, 0.0);
		float cream = 1.0 - smoothstep(0.158, 0.28, bib);
		vec3 muzzle = mix(c * 1.55 + vec3(0.042, 0.033, 0.036), white_color * vec3(1.0, 0.88, 0.72), warmth);
		c = mix(c, min(muzzle, vec3(1.0)), cream * 0.93);
		vec2 dotpos = vec2(x, uv.y);
		float pore = min(length(dotpos - vec2(0.188, 0.006)), length(dotpos - vec2(0.26, -0.028)));
		pore = min(pore, length(dotpos - vec2(0.216, -0.068)));
		c *= 0.38 + 0.62 * smoothstep(0.007, 0.021, pore);
		// The lip crease sits beneath the rounded whisker pads.
		float lip = length((pad + vec2(0.034, -0.025)) * vec2(0.76, 1.0));
		c *= 0.83 + 0.17 * smoothstep(0.0, 0.055, abs(lip - 0.131));
		float nose = length(vec2(x * 0.66, uv.y - 0.055));
		c *= 0.59 + 0.41 * smoothstep(0.038, 0.116, nose);
	}
	if (region == 1 && uv2.x > 0.0 && fur_length <= 0.0) {
		// Bare skin has soft folds over the brow and a warm flush.
		float x = abs(uv.x);
		float y = uv2.y - 0.50 + 0.10 * x + 0.16 * x * x;
		float fold = 1.0;
		for (int i = 0; i < 3; i++) {
			float d = abs(y - 0.105 * float(i) + 0.012 * sin(x * 17.0 + float(i) * 2.0));
			fold = min(fold, d + 0.05 * smoothstep(0.16, 0.42 - 0.06 * float(i), x));
		}
		c *= 1.0 - vec3(0.20, 0.30, 0.27) * (1.0 - smoothstep(0.004, 0.034, fold));
		c = mix(c, vec3(1.0, 0.36, 0.30), 0.26 * (1.0 - smoothstep(0.03, 0.22, length((vec2(x, uv2.y) - vec2(0.58, -0.2)) * vec2(0.7, 1.2)))));
	}
	if (region == 5) {
		vec3 inner = inner_ear_color * mix(vec3(0.31, 0.12, 0.18), vec3(1.03, 0.90, 0.91), smoothstep(0.25, 0.81, uv.y));
		float rim = smoothstep(0.09, 0.81, uv2.x);
		c = mix(c, inner, rim);
		// Soft ear furnishings at the fold of the pinna.
		float fan = abs(uv.x) * 0.84 + (uv.y - 0.3) * 0.34;
		float edge = 0.48 - 0.29 * abs(uv.x) + 0.037 * sin(abs(fan) * 61.0) + 0.15 * (vr - 0.5);
		vec3 fluff = mix(base_color, white_color, 0.20 + 0.4 * belly_lighten);
		c = mix(c, fluff, 0.61 * rim * (1.0 - smoothstep(edge - 0.12, edge + 0.05, uv.y)) * step(0.001, fur_length));
	}
	if (region == 6 && uv2.y > 0.01) {
		c = mix(c, pad_color, k_beans(uv) * uv2.y * step(h, 0.0));
	}

	// Fine, combed guard hairs. Fan out from the bridge of the nose and
	// follow the animal's length along the spine.
	vec3 comb = P * vec3(945.0, 1030.0, 143.0);
	if (region == 1) {
		vec2 face = vec2(abs(uv.x), uv.y - 0.055);
		float a = atan(face.y, face.x + 0.001);
		comb = vec3(a * 81.0, length(face) * 17.0, P.z * 68.0);
	} else if (region != 0) {
		comb = P * vec3(1040.0, 160.0, 945.0);
	}
	float hair = fur_length > 0.0 ? k_noise(comb * fur_density) : 0.5;
	float shade = mix(0.12, 1.0, ao) * (1.0 + (hair - 0.5) * 0.235);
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

// A soft, cool shadow under the chin and on downward-facing fur. Both passes
// use the same normal so switching shell quality keeps the same contrast.
vec3 coat_light(vec3 c, float up, float facing, float ao) {
	float top = smoothstep(-0.91, 0.88, up);
	float edge = 1.0 - clamp(facing, 0.0, 1.0);
	float sheen = edge * edge * (0.25 + top * 0.75) * ao;
	vec3 shade = mix(vec3(0.52, 0.46, 0.55), vec3(1.04, 1.02, 1.0), top);
	vec3 lit = c * shade + (c * 0.42 + vec3(0.042, 0.047, 0.068)) * sheen;
	// Black fur shines: a cool gloss along her back and head shows her shape.
	float black = 1.0 - smoothstep(0.015, 0.11, dot(c, vec3(0.3, 0.6, 0.1)));
	return lit + black * (vec3(0.036, 0.041, 0.060) * sheen + vec3(0.005, 0.0055, 0.0085) * top * top);
}
