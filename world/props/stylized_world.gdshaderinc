// Storybook surface shading shared by every MeshKit prop and island terrain.
// Vertex colours stay the art direction; a small baked detail texture,
// sampled tri-planar in world space, paints material-aware texture on top:
//   grass & leaves   sunny patches, darker clumps, blade speckle
//   sand             fine grain and wind ripples
//   stone & rock     pebbly cells and soft cracks
//   snow             blue-tinted drifts and a light glitter
//   everything       soft hand-painted blotches + a gentle bump in the light
// Fine detail fades out with distance so nothing shimmers on the tablet.
// On top: soft cloud shadows drifting over sunlit ground (faded out at night,
// via night_amount from DayNight) and a darker, glossier wet band along the
// shore just above sea level.

uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_scale = 0.33;
uniform float bump_strength = 0.55;
uniform float night_amount = 0.0;
// Towards the sun or moon, and its colour times its strength (DayNight sends both).
global uniform vec3 light_dir;
global uniform vec3 light_tint;

varying vec3 v_world;
varying vec3 v_wnormal;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
#ifdef SHY
	// CUSTOM0: the middle of the shape this vertex belongs to, and its size (0 = stays,
	// below 0 = an upright pole, whose height doesn't matter).
	if (CUSTOM0.w != 0.0) {
		vec3 to = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
		if (CUSTOM0.w < 0.0) {
			to.y = max(abs(to.y) - 7.0, 0.0);
		}
		VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(0.15, CUSTOM0.w < 0.0 ? 0.9 : 1.5, length(to) - abs(CUSTOM0.w)));
	}
#endif
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#ifdef CAM_FADE
// The see-through copy used while the camera passes close by (see cam_fade.gd).
uniform float cam_fade = 1.0;
#endif

void fragment() {
	vec3 alb = srgb_to_linear(COLOR.rgb);
	vec3 wn = normalize(v_wnormal);
	float dist = length(VERTEX);
	// Near: full detail. Far: only the big soft blotches remain.
	float near_k = 1.0 - smoothstep(18.0, 70.0, dist);

	// Tri-planar detail (the dominant axis gets most of the weight).
	vec3 bw = pow(abs(wn), vec3(6.0));
	bw /= max(bw.x + bw.y + bw.z, 1e-4);
	vec2 uv_x = v_world.zy * detail_scale;
	vec2 uv_y = v_world.xz * detail_scale;
	vec2 uv_z = v_world.xy * detail_scale;
	vec3 d = texture(detail_tex, uv_x).rgb * bw.x
		+ texture(detail_tex, uv_y).rgb * bw.y
		+ texture(detail_tex, uv_z).rgb * bw.z;
	// A second, larger octave breaks up the repeat on big terrain.
	float big = texture(detail_tex, v_world.xz * detail_scale * 0.13 + vec2(0.37, 0.61)).r;

	// What is this surface? (decided from its painted colour and slope)
	float mx = max(max(alb.r, alb.g), alb.b);
	float mn = min(min(alb.r, alb.g), alb.b);
	float sat = (mx - mn) / max(mx, 1e-4);
	float lum = dot(alb, vec3(0.2126, 0.7152, 0.0722));
	float up = smoothstep(0.45, 0.85, wn.y);
	float green = smoothstep(0.01, 0.08, alb.g - max(alb.r, alb.b));
	float sand = smoothstep(0.05, 0.2, alb.r - alb.b) * smoothstep(0.25, 0.45, lum) * (1.0 - green) * smoothstep(0.6, 0.25, sat);
	// Snow lies on top: white walls stay walls.
	float snow = smoothstep(0.55, 0.8, lum) * (1.0 - smoothstep(0.08, 0.2, sat)) * smoothstep(0.35, 0.75, wn.y);
	// Stone & rock: greys, strongest on mid tones (bright plaster only a hint).
	float stone = (1.0 - smoothstep(0.1, 0.3, sat)) * (1.0 - snow) * smoothstep(0.03, 0.12, lum)
		* (1.0 - 0.75 * smoothstep(0.5, 0.8, lum));

	vec3 col = alb;
	// Everything: soft hand-painted value blotches.
	col *= 1.0 + (d.r - 0.5) * 0.16 + (big - 0.5) * 0.14;
	// Grass & leaves: sunny patches, soft darker clumps, blade speckle.
	float g_amt = green * mix(0.7, 1.0, up);
	col = mix(col, col * vec3(1.12, 1.07, 0.80), g_amt * smoothstep(0.5, 0.85, big) * 0.8);
	col *= 1.0 - g_amt * (1.0 - smoothstep(0.25, 0.5, d.r)) * 0.14;
	col *= 1.0 + g_amt * (d.b - 0.5) * 0.34 * near_k;
	// Sand: grain and soft ripples.
	float ripple = sin(v_world.x * 2.2 + v_world.z * 0.9 + (d.r - 0.5) * 6.0) * 0.5 + 0.5;
	col *= 1.0 + sand * ((d.b - 0.5) * 0.22 * near_k - ripple * 0.05 * up);
	// Stone: pebbly cells with darker cracks.
	col *= 1.0 - stone * (1.0 - smoothstep(0.08, 0.3, d.g)) * 0.24;
	col *= 1.0 + stone * (d.b - 0.5) * 0.12 * near_k;
	// Snow: soft cool drifts, no cobbles.
	col = mix(col, col * vec3(0.88, 0.94, 1.05), snow * smoothstep(0.3, 0.8, d.r) * 0.75);
	// Drifting cloud shadows (big, slow and soft; none at night or under the sea).
	vec2 cp = v_world.xz * 0.042 + vec2(TIME * 0.032, TIME * 0.019);
	float c1 = sin(cp.x) * cos(cp.y);
	float c2 = sin(cp.x * 1.73 - cp.y * 1.29 + 1.4) * cos(cp.x * 0.81 + cp.y * 1.61);
	float cloud = smoothstep(0.18, 0.68, 0.5 + 0.34 * c1 + 0.24 * c2);
	col *= mix(1.0, 0.88, cloud * (1.0 - smoothstep(0.45, 0.78, night_amount)) * smoothstep(-0.2, 0.8, v_world.y));
	// Wet sand: a darker, glossier band on flat ground just above the waterline.
	float wet = (1.0 - smoothstep(-0.02, 0.48, v_world.y)) * smoothstep(-0.85, -0.12, v_world.y) * smoothstep(0.55, 0.85, wn.y);
	col *= mix(1.0, 0.84, wet);
	// Window glass (told by its painted blue): glossy and flat, so the sky lies in it.
	float glass = (1.0 - smoothstep(0.006, 0.014, abs(COLOR.r / max(COLOR.g, 1e-3) - 0.741))) * smoothstep(0.86, 0.88, COLOR.b)
		* smoothstep(1.06, 1.08, COLOR.b / max(COLOR.g, 1e-3)) * (1.0 - smoothstep(1.17, 1.20, COLOR.b / max(COLOR.g, 1e-3)))
		* (1.0 - smoothstep(0.3, 0.6, abs(wn.y)));
	// Two slanting glints that slide a little as the camera passes.
	float gs = fract((v_world.x + v_world.z + v_world.y * 0.9) * 0.62 + (CAMERA_POSITION_WORLD.x + CAMERA_POSITION_WORLD.z) * 0.012);
	float glint = smoothstep(0.18, 0.21, gs) * (1.0 - smoothstep(0.35, 0.38, gs)) + 0.7 * smoothstep(0.43, 0.45, gs) * (1.0 - smoothstep(0.49, 0.51, gs));
	col = mix(col, mix(alb, vec3(1.0), glint * 0.30), glass);
	ALBEDO = col;

	// Gentle bump from the detail (surface-gradient bump, no tangents needed).
	// Height for the bump: cells only on stone, soft drifts on snow.
	float h = d.r * 0.4 + d.b * 0.3 * (1.0 - snow) + d.g * 0.6 * stone;
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
	float bump = bump_strength * near_k * (0.3 + stone * 0.7 + sand * 0.3 + g_amt * 0.25) * (1.0 - snow * 0.6) * (1.0 - glass);
	NORMAL = normalize(abs(det) * NORMAL - grad * bump * 0.02);

	ROUGHNESS = mix(mix(mix(0.86, 0.6, snow), 0.26, wet), 0.18, glass);
	SPECULAR = mix(mix(0.28 + snow * 0.2, 0.66, wet), 0.6, glass);
	// Less sky light reaches what faces down: under roofs, decks and treetops.
	AO = 1.0 - 0.24 * smoothstep(0.1, 0.95, -wn.y);
	// Snow glitter: here and there a soft star the size of a coin glows up and fades
	// again by itself. (It must never depend on the view: that turned every pale
	// floor into a storm of blinking pixels as soon as the camera moved.)
	vec2 gp = v_world.xz * 1.6;
	float gh = fract(sin(dot(floor(gp), vec2(12.9898, 78.233))) * 43758.5453);
	vec2 gc = fract(gp) - 0.5 - (vec2(fract(gh * 37.0), fract(gh * 91.0)) - 0.5) * 0.7;
	float gw = pow(0.5 + 0.5 * sin(TIME * (0.8 + gh) + gh * 60.0), 5.0);
	float glit = smoothstep(0.055, 0.0, length(gc)) * step(0.72, gh) * gw * snow * (1.0 - smoothstep(7.0, 16.0, dist));
	EMISSION = vec3(0.9, 0.95, 1.0) * glit * 0.6;
	// Looking towards the sun, light shines through the leaves (and a little through grass).
	float thru = max(dot(normalize(v_world - CAMERA_POSITION_WORLD), light_dir), 0.0);
	EMISSION += alb * light_tint * vec3(1.15, 1.05, 0.55) * (thru * thru * thru * green * mix(0.42, 0.16, up) * smoothstep(0.0, 0.6, v_world.y));
	RIM = 0.12;
	RIM_TINT = 0.55;
#ifdef CAM_FADE
	ALPHA = cam_fade;
#endif
}
