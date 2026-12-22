// Big glossy kitten eyes: slit pupil, radial iris, sparkly catch-lights and
// shader-driven eyelids (blink, sleepy, slow-blink, almond shape).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform vec3 iris_left : source_color = vec3(0.35, 0.75, 0.95);
uniform vec3 iris_right : source_color = vec3(0.35, 0.75, 0.95);
uniform vec3 lid_color : source_color = vec3(0.9, 0.6, 0.3);
uniform float pupil = 0.45;        // 0 = slit, 1 = round and dilated
uniform float round_pupil = 0.0;   // 1 = always round: a kittycorn's
global uniform float daylight;     // 1 by day, hardly any at night (see DayNight)
uniform float blink = 0.0;         // 0 = open, 1 = closed
uniform float almond = 0.15;       // 0 = round, 1 = slanted almond (Siamese)
uniform float iris_angle = 0.94;   // angular radius of the iris
uniform float happy = 0.0;         // 0..1 joyful crescent ^ ^ smile
uniform float surprised = 0.0;     // 0..1 widened lids & dilated pupils
uniform float sleepy = 0.0;        // 0..1 cozy half-closed upper lids

varying vec4 v_e;

void vertex() {
	v_e = CUSTOM0;
}

void fragment() {
	vec3 q = normalize(v_e.xyz);
	float side = v_e.w;
	float ox = q.x * side;   // positive towards the outer corner
	vec3 iris_c = side > 0.0 ? iris_left : iris_right;

	// Iris and pupil sit in the middle of what shows of the eye, looking straight ahead.
	vec3 g = normalize(q + vec3(-0.17 * side, 0.02, 0.0));
	float ang = acos(clamp(g.z, -1.0, 1.0));
	float r = ang / iris_angle;
	// atan(0, 0) at the exact eye centre is NaN on some GPUs (bloom squares).
	float theta = abs(g.x) + abs(g.y) > 1e-5 ? atan(g.y, g.x) : 0.0;
	vec3 col;
	if (r < 1.0) {
		// Bright and a little golden round the pupil, the iris colour, a dark ring at the rim.
		float streak = 0.90 + 0.10 * sin(theta * 23.0 + sin(theta * 7.0) * 2.0) + 0.05 * sin(theta * 41.0 + r * 9.0);
		vec3 inner = mix(iris_c * 1.35 + vec3(0.10, 0.08, 0.02), vec3(1.0, 0.90, 0.42), 0.16);
		col = mix(inner, iris_c, smoothstep(0.25, 0.62, r));
		col = mix(col, iris_c * 0.42, smoothstep(0.62, 0.95, r)) * streak;
		col = mix(col, iris_c * 0.07, smoothstep(0.84, 1.0, r));
		// Light falls in from above and gathers in a glow at the bottom, as in a glass marble.
		col *= mix(1.0, 0.66, smoothstep(0.0, 0.85, q.y));
		col += (iris_c * 0.75 + vec3(0.05)) * (1.0 - smoothstep(-0.62, 0.05, q.y)) * (1.0 - smoothstep(0.60, 0.98, r)) * smoothstep(0.20, 0.55, r);
		vec2 e = g.xy / sin(iris_angle);
		float p_eff = clamp(pupil + surprised * 0.40 - happy * 0.08, 0.0, 1.0);
		float pw = mix(0.16, 0.84, p_eff);
		float pd = length(e / mix(vec2(pw, 0.84), vec2(0.44 + 0.22 * p_eff), round_pupil));
		col = mix(col, vec3(0.010, 0.010, 0.022), 1.0 - smoothstep(0.86, 1.02, pd));
	} else {
		col = vec3(0.80, 0.78, 0.76) * mix(1.0, 0.6, smoothstep(0.0, 0.8, q.y));
	}

	// Sparkly catch-lights: a big soft one up on the left, a little one across from it and a
	// speck (kept in eye space for that cartoon twinkle).
	float c1 = 1.0 - smoothstep(0.80, 1.0, length((q.xy - vec2(-0.31, 0.36)) / vec2(0.185, 0.225)));
	float c2 = 1.0 - smoothstep(0.75, 1.0, length((q.xy - vec2(0.33, -0.34)) / vec2(0.105, 0.095)));
	float c3 = 1.0 - smoothstep(0.70, 1.0, length((q.xy - vec2(-0.05, 0.56)) / vec2(0.06)));
	c1 *= step(0.0, q.z);
	c2 *= step(0.0, q.z);
	c3 *= step(0.0, q.z);
	col = mix(col, vec3(1.0), clamp(c1 + c2 * 0.75 + c3 * 0.7, 0.0, 1.0));
	vec3 emission = vec3(1.0) * (c1 * (0.95 + surprised * 0.45) + c2 * 0.45 + c3 * 0.4);

	// Eyelids.
	// Closed (blink = 1) the lids overlap slightly so no iris slit shows.
	float up_open = 0.76 - almond * 0.22 + almond * 0.28 * ox + surprised * 0.14 - sleepy * 0.44;
	float lo_open = -0.76 + almond * 0.26 - almond * 0.1 * ox - surprised * 0.12;
	float smile_arc = 0.18 - 0.58 * q.x * q.x;
	lo_open = mix(lo_open, smile_arc, happy);
	up_open = mix(up_open, smile_arc + 0.09, happy);
	float upper = mix(up_open, -0.21, blink);
	float lower = mix(lo_open, -0.16, blink);
	float lid_up = smoothstep(upper - 0.015, upper + 0.015, q.y);
	float lid_lo = 1.0 - smoothstep(lower - 0.015, lower + 0.015, q.y);
	float lid = max(lid_up, lid_lo);
	// (The upper line gets thicker to the outside, like lashes.)
	float lash = 0.075 + 0.075 * smoothstep(0.0, 0.8, ox);
	float liner = max(1.0 - smoothstep(lash * 0.45, lash, abs(q.y - upper)),
		(1.0 - smoothstep(0.02, 0.05, abs(q.y - lower))) * 0.8);
	// The upper lid throws a little shade on the eye.
	col *= mix(1.0, 0.70, (1.0 - smoothstep(0.0, 0.26, upper - q.y)) * (1.0 - clamp(c1 + c3, 0.0, 1.0)));
	col = mix(col, vec3(0.06, 0.045, 0.045), liner * step(0.0, q.z));
	vec3 lid_c = lid_color * mix(0.72, 1.0, smoothstep(0.05, 0.40, lid_up > lid_lo ? q.y - upper : lower - q.y));
	col = mix(col, lid_c, lid * (1.0 - liner * step(0.0, q.z)));
	emission *= 1.0 - max(lid, liner);
	// Her lids have some of their own colour, like her fur (kitten_coat.gdshaderinc).
	float own = round_pupil * lid * (1.0 - liner * step(0.0, q.z));
	emission += lid_color * vec3(0.46, 0.38, 0.16) * (daylight * own);
	emission += col * vec3(0.5, 0.46, 0.3) * (round_pupil * daylight * (1.0 - max(lid, liner)));
	col *= mix(vec3(1.0), vec3(0.75, 0.75, 0.68), daylight * own);

	ALBEDO = col;
	EMISSION = emission;
	ROUGHNESS = mix(0.10, 0.85, lid);
	SPECULAR = mix(0.28, 0.2, lid);   // (More, and the sky turns her pupils blue.)
}
