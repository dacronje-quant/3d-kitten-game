// Procedural PBR craft/textile/metal/gem shader for Whisker Isles outfits.
// Shared across all opaque outfit surfaces (1 draw call per outfit item).
// Vertex attributes:
//   COLOR.rgb  = sRGB base albedo, COLOR.a = linear vertex AO (0.35..1.0)
//   UV         = parametric garment UVs
//   CUSTOM0    = (mat_id, pat_id, scale, glow_accent)
//   CUSTOM1    = (sec_r, sec_g, sec_b, pat_metal) in sRGB
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

varying vec4 v_mat;
varying vec4 v_sec;
varying vec3 v_local;
varying float v_up;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.71, 0.113));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

vec3 perturb(vec3 n, vec3 t, vec3 b, vec2 grad, float strength) {
	float tl = length(t);
	float bl = length(b);
	if (tl < 0.001 || bl < 0.001) {
		return n;
	}
	return normalize(n - (t / tl) * (grad.x * strength) - (b / bl) * (grad.y * strength));
}

// 5-point star signed distance in [-0.5, 0.5]^2 cell space.
float star5_mask(vec2 p, float r) {
	float len = length(p);
	float ang = (abs(p.x) + abs(p.y) > 1e-5) ? atan(p.y, p.x) : 0.0;
	float sector = 1.25663706; // TAU / 5.0
	float a = mod(ang + 1.5707963, sector) - sector * 0.5;
	float star_r = r * mix(0.46, 1.0, pow(0.5 + 0.5 * cos(a * 5.0), 1.4));
	return 1.0 - smoothstep(star_r - 0.035, star_r + 0.035, len);
}

void vertex() {
	v_mat = CUSTOM0;
	v_sec = CUSTOM1;
	v_local = VERTEX;
	v_up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	float ao = clamp(COLOR.a, 0.35, 1.0);
	vec3 sec = srgb_to_linear(v_sec.rgb);
	int mat = int(v_mat.x + 0.5);
	int pat = int(v_mat.y + 0.5);
	float sc = max(v_mat.z, 0.5);
	float glow = v_mat.w;
	float pat_metal = v_sec.a;

	vec2 uv = UV;
	// Fade the thread relief before a stitch becomes smaller than a pixel.
	vec2 footprint = fwidth(uv * sc);
	float detail = 1.0 - smoothstep(0.07, 0.25, max(footprint.x, footprint.y));
	float rough = 0.80;
	float metal = 0.0;
	float spec = 0.30;
	float rim = 0.18;
	float rim_tint = 0.45;
	vec3 emi = vec3(0.0);
	vec2 grad = vec2(0.0);
	float bump_str = 0.0;

	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 2.4);

	if (mat == 0) {
		// CLOTH: crisp diagonal cotton/twill cross-weave
		float wu = sin(uv.x * sc * 12.0 + uv.y * sc * 6.0);
		float wv = sin(uv.y * sc * 12.0 - uv.x * sc * 4.0);
		float weave = wu * wv;
		alb *= 1.0 + weave * 0.07 * detail;
		grad = vec2(cos(uv.x * sc * 12.0 + uv.y * sc * 6.0), cos(uv.y * sc * 12.0 - uv.x * sc * 4.0));
		bump_str = 0.08;
		rough = 0.80;
		spec = 0.25;
		rim = 0.18;
		rim_tint = 0.45;
	} else if (mat == 1) {
		// KNIT: chunky 3D chevron/rib cable-knit wool
		float u_w = uv.x * sc * 3.0;
		float v_w = uv.y * sc * 4.2;
		float rib = cos(u_w * 6.2831853);
		float v_chev = abs(fract(u_w) - 0.5) * 2.0;
		float stitch = sin(v_w * 6.2831853 + v_chev * 3.4);
		float h_val = rib * 0.65 + stitch * 0.35;
		alb *= 0.91 + 0.19 * h_val * detail;
		float du = -sin(u_w * 6.2831853) * 0.9 + cos(v_w * 6.2831853 + v_chev * 3.4) * (fract(u_w) < 0.5 ? -0.45 : 0.45);
		float dv = cos(v_w * 6.2831853 + v_chev * 3.4) * 0.55;
		grad = vec2(du, dv);
		bump_str = 0.28;
		rough = 0.92;
		spec = 0.14;
		rim = 0.48;
		rim_tint = 0.25;
	} else if (mat == 2) {
		// VELVET_FELT: fine napped micro-grain + grazing velvet sheen
		float nap = noise3(v_local * 55.0);
		alb *= 0.93 + 0.14 * nap;
		alb = mix(alb, alb * 1.32 + vec3(0.05), fresnel * 0.55);
		grad = vec2(noise2(uv * sc * 9.0) - 0.5, noise2(uv * sc * 9.0 + vec2(3.7, 1.9)) - 0.5);
		bump_str = 0.07;
		rough = 0.88;
		spec = 0.22;
		rim = 0.52;
		rim_tint = 0.72;
	} else if (mat == 3) {
		// LEATHER: pebbled cellular grain + supple semi-gloss sheen
		vec2 lp = uv * sc * 5.0;
		float g0 = noise2(lp);
		float gx = noise2(lp + vec2(0.18, 0.0)) - g0;
		float gy = noise2(lp + vec2(0.0, 0.18)) - g0;
		alb *= 0.92 + 0.15 * g0;
		grad = vec2(gx, gy) * 5.0;
		bump_str = 0.14;
		rough = 0.42 + (1.0 - g0) * 0.10;
		spec = 0.58;
		rim = 0.22;
		rim_tint = 0.50;
	} else if (mat == 4) {
		// METAL: brushed/polished gold, silver, brass, steel
		float streak = noise2(vec2(uv.x * sc * 1.4, uv.y * sc * 16.0));
		alb *= 0.92 + 0.14 * streak;
		alb += vec3(0.08, 0.07, 0.05) * fresnel;
		grad = vec2(0.0, (streak - 0.5) * 0.6);
		bump_str = 0.05;
		metal = 0.88;
		rough = 0.19 + 0.09 * streak;
		spec = 0.88;
		rim = 0.25;
		rim_tint = 0.85;
		if (glow > 0.02) {
			emi += alb * glow * 0.55;
		}
	} else if (mat == 5) {
		// GEM_PEARL: iridescent pearls & faceted cut jewels
		vec3 irid = 0.5 + 0.5 * sin(fresnel * 5.5 + vec3(0.0, 2.1, 4.2));
		alb = mix(alb, mix(alb, irid, 0.28), fresnel * 0.7);
		vec3 refl = reflect(-VIEW, NORMAL);
		float glint = pow(max(dot(refl, normalize(vec3(0.38, 0.82, 0.44))), 0.0), 22.0);
		float glint2 = pow(max(dot(refl, normalize(vec3(-0.45, 0.65, 0.60))), 0.0), 18.0);
		emi += (alb * 0.35 + vec3(0.65)) * (glint * 1.15 + glint2 * 0.55 + glow * 0.35);
		metal = 0.14;
		rough = 0.09;
		spec = 0.95;
		rim = 0.42;
		rim_tint = 0.20;
	} else if (mat == 6) {
		// GLOSS_ENAMEL: glossy acetate / lacquered enamel / acrylic
		alb += vec3(0.04) * fresnel;
		metal = 0.08;
		rough = 0.18;
		spec = 0.80;
		rim = 0.30;
		rim_tint = 0.15;
	} else if (mat == 7) {
		// STRAW: braided woven straw bands
		float row = floor(uv.y * sc * 3.0);
		float u_s = uv.x * sc * 4.5 + mod(row, 2.0) * 0.5;
		float v_s = fract(uv.y * sc * 3.0);
		float braid = sin(u_s * 6.2831853) * sin(v_s * 3.1415926);
		float shade = 0.88 + 0.20 * (braid * 0.5 + 0.5);
		alb *= shade * (0.94 + 0.12 * hash21(vec2(floor(u_s), row)));
		grad = vec2(cos(u_s * 6.2831853) * 0.6, cos(v_s * 3.1415926) * 0.9);
		bump_str = 0.22;
		rough = 0.84;
		spec = 0.22;
		rim = 0.24;
		rim_tint = 0.40;
	} else if (mat == 8) {
		// PLUSH_FUR: fluffy sherpa / fleece / pom-pom trim
		float n1 = noise3(v_local * 26.0);
		float n2 = noise3(v_local * 58.0);
		float puff = n1 * 0.65 + n2 * 0.35;
		alb *= 0.88 + 0.20 * puff;
		alb = mix(alb, min(alb * 1.18 + vec3(0.06), vec3(1.0)), fresnel * 0.6);
		grad = vec2(n1 - 0.5, n2 - 0.5) * 1.4;
		bump_str = 0.24;
		rough = 0.96;
		spec = 0.10;
		rim = 0.72;
		rim_tint = 0.15;
	} else if (mat == 9) {
		// SATIN_SILK: lustrous flowing satin/silk ribbon
		float sheen = sin((uv.x * 1.5 + uv.y * 2.5) * sc * 2.2) * 0.5 + 0.5;
		alb *= 0.93 + 0.12 * sheen;
		alb = mix(alb, alb * 1.24 + vec3(0.06), fresnel * 0.48);
		grad = vec2(cos((uv.x * 1.5 + uv.y * 2.5) * sc * 2.2) * 0.25, 0.0);
		bump_str = 0.06;
		metal = 0.12;
		rough = 0.30;
		spec = 0.68;
		rim = 0.42;
		rim_tint = 0.60;
	} else {
		// FEATHER_HORN (10): striated barbs / natural horn / turtle scutes
		float barb = sin(uv.x * sc * 14.0 + noise2(uv * sc * 3.0) * 2.2);
		alb *= 0.91 + 0.14 * (barb * 0.5 + 0.5);
		grad = vec2(cos(uv.x * sc * 14.0), 0.15 * sin(uv.y * sc * 4.0));
		bump_str = 0.13;
		rough = 0.50;
		spec = 0.42;
		rim = 0.28;
		rim_tint = 0.50;
	}

	// Procedural UV patterns
	if (pat == 1) {
		// POLKA_DOTS: staggered honeycomb dots
		vec2 gp = uv * vec2(sc * 1.5, sc * 1.5);
		float row = floor(gp.y);
		gp.x += mod(row, 2.0) * 0.5;
		float d = length(fract(gp) - 0.5);
		float dot_m = 1.0 - smoothstep(0.20, 0.26, d);
		alb = mix(alb, sec, dot_m);
	} else if (pat == 2) {
		// STRIPES: clean bands along UV.y
		float s = sin(uv.y * sc * 3.1415926);
		float st = smoothstep(-0.08, 0.08, s);
		alb = mix(alb, sec, st * 0.85);
	} else if (pat == 3) {
		// STARS_MOONS: metallic golden stars with gentle magical twinkle
		vec2 gp = uv * vec2(sc * 1.1, sc * 1.1);
		vec2 cell = floor(gp);
		float rnd = hash21(cell);
		vec2 fp = fract(gp) - 0.5;
		vec2 jitter = (vec2(hash21(cell + 13.7), hash21(cell + 41.2)) - 0.5) * 0.28;
		float st = step(0.32, rnd) * star5_mask(fp - jitter, 0.24);
		float tw = 0.65 + 0.35 * sin(TIME * 2.6 + rnd * 25.0);
		alb = mix(alb, sec, st);
		metal = mix(metal, max(0.86, pat_metal), st);
		rough = mix(rough, 0.20, st);
		emi += sec * st * (0.45 + 0.55 * tw) * max(0.5, glow);
	} else if (pat == 4) {
		// PLAID: cozy woven tartan check
		vec2 gp = fract(uv * sc * 0.75);
		float bx = smoothstep(0.22, 0.26, gp.x) * (1.0 - smoothstep(0.46, 0.50, gp.x));
		float by = smoothstep(0.22, 0.26, gp.y) * (1.0 - smoothstep(0.46, 0.50, gp.y));
		float thin_x = smoothstep(0.73, 0.76, gp.x) * (1.0 - smoothstep(0.79, 0.82, gp.x));
		float thin_y = smoothstep(0.73, 0.76, gp.y) * (1.0 - smoothstep(0.79, 0.82, gp.y));
		float band = clamp(bx * 0.55 + by * 0.55, 0.0, 0.85);
		alb = mix(alb, sec, band * 0.72);
		alb = mix(alb, mix(sec, vec3(1.0), 0.35), clamp(thin_x + thin_y, 0.0, 1.0) * 0.85);
	} else if (pat == 5) {
		// STITCHING: dashed topstitching near v=0.10 and v=0.90
		float edge_d = min(abs(uv.y - 0.10), abs(uv.y - 0.90));
		float line_m = 1.0 - smoothstep(0.012, 0.024, edge_d);
		float dash = smoothstep(0.22, 0.32, fract(uv.x * sc * 3.5)) * (1.0 - smoothstep(0.74, 0.84, fract(uv.x * sc * 3.5)));
		float stitch_m = line_m * dash;
		float groove_m = (1.0 - smoothstep(0.018, 0.040, edge_d)) * (1.0 - stitch_m);
		alb *= 1.0 - groove_m * 0.14;
		alb = mix(alb, sec, stitch_m * 0.92);
		metal = mix(metal, pat_metal, stitch_m);
		bump_str = max(bump_str, stitch_m * 0.15);
	} else if (pat == 6) {
		// GOLD_TRIM: ornate metallic trim band along garment edges
		float edge = max(1.0 - smoothstep(0.11, 0.15, uv.y), smoothstep(0.85, 0.89, uv.y));
		float bead = 0.88 + 0.18 * sin(uv.x * sc * 8.0);
		alb = mix(alb, sec * bead, edge);
		metal = mix(metal, 0.88, edge);
		rough = mix(rough, 0.22, edge);
		spec = mix(spec, 0.88, edge);
	} else if (pat == 7) {
		// HEX_SCUTE: concentric scute growth rings + border highlight
		vec2 p = abs(uv - 0.5) * 2.0;
		float d = max(p.x, p.y);
		float rings = sin(d * sc * 3.5) * 0.5 + 0.5;
		float rim_m = smoothstep(0.78, 0.94, d);
		alb *= 0.90 + 0.14 * rings;
		alb = mix(alb, sec, rim_m * 0.82);
		grad += normalize(uv - 0.5 + vec2(1e-4)) * cos(d * sc * 3.5) * 0.35;
		bump_str = max(bump_str, 0.16);
	}

	if (glow > 0.05 && mat != 4 && mat != 5) {
		emi += alb * glow;
	}

	// Cool bounce in the folds and warm light on the crown of a form. This
	// follows the actual surface even when the kitten rolls onto her side.
	float top = smoothstep(-0.65, 0.85, v_up);
	vec3 dye = mix(vec3(0.48, 0.51, 0.69), vec3(0.97, 0.90, 0.87), top);
	NORMAL = perturb(NORMAL, TANGENT, BINORMAL, grad, bump_str * detail);
	if (mat == 4 || mat == 5 || mat == 6 || metal > 0.6) {
		// Broad reflected sky and a narrow warm highlight on polished edges.
		vec3 ray = reflect(-VIEW, NORMAL);
		float horizon = ray.y + 0.18 * ray.x;
		float ribbon = 1.0 - smoothstep(0.03, 0.16, abs(horizon - 0.34));
		float bounce = 1.0 - smoothstep(0.0, 0.23, abs(horizon + 0.67));
		emi += (alb + vec3(0.15)) * (0.09 + metal * 0.46)
			* (vec3(1.0, 0.92, 0.74) * ribbon + vec3(0.33, 0.51, 0.79) * bounce);
	} else if (mat == 2 || mat == 9) {
		float sheen = pow(1.0 - abs(ndotv - 0.34), 5.0);
		emi += sheen * (alb + vec3(0.09)) * (0.1 + 0.24 * top);
	}
	ALBEDO = alb * dye * ao;
	EMISSION = emi * ao * 0.82;
	ROUGHNESS = clamp(rough, 0.05, 0.98);
	METALLIC = clamp(metal, 0.0, 1.0);
	SPECULAR = spec * 0.82;
	RIM = rim * 0.50;
	RIM_TINT = rim_tint;
}
