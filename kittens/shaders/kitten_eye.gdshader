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
uniform float iris_angle = 1.05;   // angular radius of the iris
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

	float ang = acos(clamp(q.z, -1.0, 1.0));
	float r = ang / iris_angle;
	// atan(0, 0) at the exact eye centre is NaN on some GPUs (bloom squares).
	float theta = abs(q.x) + abs(q.y) > 1e-5 ? atan(q.y, q.x) : 0.0;
	vec3 col;
	if (r < 1.0) {
		float streak = 0.86 + 0.14 * sin(theta * 23.0 + sin(theta * 7.0) * 2.0);
		vec3 inner = mix(iris_c * 1.3 + vec3(0.1, 0.08, 0.0), vec3(0.98, 0.88, 0.35), 0.12);
		col = mix(inner, iris_c * 0.6, smoothstep(0.15, 0.95, r)) * streak;
		col = mix(col, iris_c * 0.12, smoothstep(0.85, 1.0, r));
		vec2 e = q.xy / sin(iris_angle);
		float p_eff = clamp(pupil + surprised * 0.40 - happy * 0.08, 0.0, 1.0);
		float pw = mix(0.1, 0.62, p_eff);
		float pd = length(e / mix(vec2(pw, 0.82), vec2(0.44 + 0.22 * p_eff), round_pupil));
		col = mix(col, vec3(0.015, 0.015, 0.03), 1.0 - smoothstep(0.88, 1.0, pd));
	} else {
		col = vec3(0.72, 0.7, 0.66);
	}

	// Sparkly catch-lights (kept in eye space for that cartoon twinkle).
	float c1 = smoothstep(0.986, 0.992, dot(q, normalize(vec3(-0.38, 0.42, 0.82))));
	float c2 = smoothstep(0.995, 0.997, dot(q, normalize(vec3(0.3, -0.34, 0.89))));
	float sparkle = max(c1, c2 * 0.85);
	col = mix(col, vec3(1.0), sparkle);
	vec3 emission = vec3(1.0) * (c1 * (1.2 + surprised * 0.45) + c2 * 0.7);

	// Eyelids.
	// Closed (blink = 1) the lids overlap slightly so no iris slit shows.
	float up_open = 0.8 - almond * 0.22 + almond * 0.28 * ox + surprised * 0.14 - sleepy * 0.44;
	float lo_open = -0.76 + almond * 0.26 - almond * 0.1 * ox - surprised * 0.12;
	float smile_arc = 0.18 - 0.58 * q.x * q.x;
	lo_open = mix(lo_open, smile_arc, happy);
	up_open = mix(up_open, smile_arc + 0.09, happy);
	float upper = mix(up_open, -0.21, blink);
	float lower = mix(lo_open, -0.16, blink);
	float lid_up = smoothstep(upper - 0.015, upper + 0.015, q.y);
	float lid_lo = 1.0 - smoothstep(lower - 0.015, lower + 0.015, q.y);
	float lid = max(lid_up, lid_lo);
	float liner = max(1.0 - smoothstep(0.0, 0.07, abs(q.y - upper)),
		(1.0 - smoothstep(0.0, 0.045, abs(q.y - lower))) * 0.8);
	col = mix(col, vec3(0.06, 0.045, 0.045), liner * step(0.0, q.z));
	col = mix(col, lid_color, lid * (1.0 - liner * step(0.0, q.z)));
	emission *= 1.0 - max(lid, liner);
	// Her lids have some of their own colour, like her fur (kitten_coat.gdshaderinc).
	float own = round_pupil * lid * (1.0 - liner * step(0.0, q.z));
	emission += lid_color * vec3(0.46, 0.38, 0.16) * (daylight * own);
	emission += col * vec3(0.5, 0.46, 0.3) * (round_pupil * daylight * (1.0 - max(lid, liner)));
	col *= mix(vec3(1.0), vec3(0.75, 0.75, 0.68), daylight * own);

	ALBEDO = col;
	EMISSION = emission;
	ROUGHNESS = mix(0.05, 0.85, lid);
	SPECULAR = mix(0.9, 0.2, lid);
}
