// Translucent outfit shader for Whisker Isles:
// optical glasses lenses, gradient polarized sunglasses, iridescent veined
// fairy/butterfly wings, sheer ballerina tulle, and glowing halos/thrusters.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

varying vec4 v_mat;
varying vec4 v_sec;
varying vec3 v_local;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	v_mat = CUSTOM0;
	v_sec = CUSTOM1;
	v_local = VERTEX;
}

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	float ao = clamp(COLOR.a, 0.35, 1.0);
	vec3 sec = srgb_to_linear(v_sec.rgb);
	int style = int(v_mat.x + 0.5);
	float sc = max(v_mat.z, 1.0);
	float glow = v_mat.w;

	vec2 uv = UV;
	float ndotv = abs(dot(NORMAL, VIEW));
	float fresnel = pow(1.0 - clamp(ndotv, 0.0, 1.0), 2.2);

	float alpha = 0.5;
	float rough = 0.10;
	float metal = 0.0;
	float spec = 0.9;
	vec3 emi = vec3(0.0);

	if (style <= 1) {
		// The curved reflection sits high on the lens, clear of the pupil.
		vec2 q = (uv - vec2(0.5)) * 2.0;
		float band = q.y + 0.38 * q.x * q.x - 0.17 * q.x;
		float window = (1.0 - smoothstep(0.04, 0.12, abs(band - 0.62)))
			* (1.0 - smoothstep(0.12, 0.55, abs(q.x + 0.34)));
		float edge = smoothstep(0.60, 0.92, length(q));
		vec3 sky = vec3(0.59, 0.84, 1.0);
		if (style == 0) {
			alb = mix(alb, sky, edge * 0.6);
			alpha = 0.035 + 0.10 * edge + 0.30 * window + fresnel * 0.12;
		} else {
			alb = mix(mix(alb, sec, 0.16), alb * 0.36, smoothstep(0.14, 0.82, uv.y));
			alpha = mix(0.59, 0.88, uv.y);
			metal = 0.17;
		}
		emi = sky * (window * 0.38 + edge * 0.055);
		rough = 0.19;
		spec = 0.34;
	} else if (style == 2) {
		// FAIRY_WING: iridescent gossamer membrane with glowing procedural veins
		vec2 rel = vec2(uv.x, (uv.y - 0.5) * 1.45);
		float r = length(rel);
		float ang = (abs(rel.x) + abs(rel.y) > 1e-5) ? atan(rel.y, rel.x) : 0.0;
		float v_main = pow(abs(sin(ang * 5.0 + sin(r * 6.0) * 0.35)), 16.0);
		float v_cross = pow(abs(sin(r * 16.0 + ang * 2.0)), 22.0) * smoothstep(0.18, 0.85, r);
		float vein = clamp(v_main * 0.9 + v_cross * 0.55, 0.0, 1.0);
		float edge = smoothstep(0.78, 0.98, max(uv.x, abs(uv.y - 0.5) * 2.0));
		vec3 irid = 0.55 + 0.45 * sin(fresnel * 5.2 + uv.x * 4.5 + TIME * 0.9 + vec3(0.0, 2.1, 4.2));
		vec2 sp_cell = floor(uv * 22.0);
		float sp_r = hash21(sp_cell);
		float spark = step(0.90, sp_r) * (1.0 - smoothstep(0.08, 0.32, length(fract(uv * 22.0) - 0.5)))
			* (0.5 + 0.5 * sin(TIME * 3.5 + sp_r * 30.0));
		// (Its own colour first: the pink ones are pink and the golden ones golden.)
		vec3 base_c = mix(alb, sec, 0.22 * smoothstep(0.35, 0.95, uv.x));
		vec3 pale = mix(alb, vec3(1.0), 0.42);
		alb = mix(base_c, irid, 0.12 + fresnel * 0.22);
		alb = mix(alb, pale, clamp(vein * 0.7 + edge * 0.45, 0.0, 1.0));
		alpha = clamp(0.62 + vein * 0.26 + edge * 0.22 + fresnel * 0.12, 0.5, 0.92);
		emi = alb * (0.05 + vein * 0.17 + edge * 0.18 + glow * 0.11) + vec3(1.0, 0.98, 0.92) * spark * 1.2;
		rough = 0.27;
		spec = 0.56;
	} else if (style == 3) {
		// TULLE: sheer criss-cross mesh net fabric with sparkly glitter
		vec2 mp = uv * vec2(sc * 4.5, sc * 2.8);
		float net_a = abs(sin((mp.x + mp.y) * 3.1415926));
		float net_b = abs(sin((mp.x - mp.y) * 3.1415926));
		float thread = 1.0 - smoothstep(0.18, 0.42, min(net_a, net_b));
		float waist = 1.0 - smoothstep(0.0, 0.18, uv.y);
		float hem = smoothstep(0.86, 0.97, uv.y);
		vec2 gl_cell = floor(uv * 32.0);
		float gl_r = hash21(gl_cell);
		float glitter = step(0.94, gl_r) * (0.5 + 0.5 * sin(TIME * 4.0 + gl_r * 40.0));
		alb = mix(alb, sec, hem * 0.65);
		alb = mix(alb, vec3(1.0), glitter * 0.6);
		alpha = clamp(0.34 + thread * 0.28 + waist * 0.42 + hem * 0.34 + fresnel * 0.18, 0.28, 0.88);
		emi = vec3(1.0, 0.96, 1.0) * glitter * 0.42 + alb * 0.08;
		rough = 0.35;
		spec = 0.65;
	} else if (style == 5) {
		// A continuous outline and a high reflection keep the helmet visible
		// against white inventory cards without clouding the kitten's face.
		float ring = smoothstep(0.18, 0.92, fresnel);
		float glint = smoothstep(0.945, 0.985, dot(NORMAL, normalize(vec3(-0.45, 0.73, 0.52))));
		alb = mix(vec3(0.33, 0.66, 0.90), vec3(0.09, 0.35, 0.68), ring);
		emi = vec3(0.8, 0.94, 1.0) * (0.6 * glint + 0.12 * ring);
		alpha = 0.059 + 0.56 * ring + 0.28 * glint;
		spec = 0.4;
		rough = 0.23;
	} else {
		// HALO_AURA (4): soft glowing aura / thruster plasma core
		float edge_fade = sin(clamp(uv.y, 0.0, 1.0) * 3.1415926);
		float pulse = 0.86 + 0.14 * sin(TIME * 3.2 + uv.x * 6.2831853);
		alpha = clamp(edge_fade * (0.52 + fresnel * 0.25) * pulse, 0.0, 0.85);
		emi = mix(alb, sec, 0.35) * (1.5 + glow) * pulse;
		rough = 0.20;
		spec = 0.40;
	}

	ALBEDO = alb * ao * vec3(0.79, 0.81, 0.91);
	EMISSION = emi;
	ALPHA = alpha;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}
