// A fixed, curved cornea. Only the iris moves when the kitten glances.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 iris_left : source_color;
uniform vec3 iris_right : source_color;
uniform vec3 lid_color : source_color;
uniform float pupil = 0.45;
uniform float round_pupil = 0.0;
global uniform float daylight;
uniform float blink = 0.0;
uniform float almond = 0.15;
uniform float happy = 0.0;
uniform float surprised = 0.0;
uniform float sleepy = 0.0;
uniform vec2 glance;
varying vec4 v_e;

void vertex() {
	v_e = CUSTOM0;
}

float gleam(vec2 e, vec2 at, float radius, float aa) {
	return 1.0 - smoothstep(radius - aa, radius + aa, length(e - at));
}

void fragment() {
	vec2 p = v_e.xy;
	float ox = p.x * v_e.w;
	vec3 iris = v_e.w > 0.0 ? iris_left : iris_right;
	float aa = clamp(fwidth(p.y) * 0.55, 0.009, 0.08);
	float tilt = (0.046 + 0.18 * almond) * ox;
	float shape = sqrt(max(0.0, 1.0 - p.x * p.x));
	shape *= 1.0 - almond * (0.24 + 0.29 * p.x * p.x);
	float upper = tilt + shape * (0.91 - 0.7 * sleepy + 0.09 * surprised);
	float lower = tilt - shape * (0.86 + 0.08 * surprised);
	float shut = mix(0.20 - 0.51 * p.x * p.x, -0.20 + 0.21 * p.x * p.x, blink);
	float closed = max(happy, blink);
	upper = mix(upper, shut, closed);
	lower = mix(lower, shut, closed);
	float edge = max(p.y - upper, lower - p.y);
	float lash = mix(0.052, 0.098, smoothstep(-0.3, 0.4, p.y)) * (1.0 - closed * p.x * p.x);
	float lid = smoothstep(lash - aa, lash + aa, edge);
	float line = smoothstep(-0.044 - aa, -0.044 + aa, edge);

	vec2 q = p - glance + vec2(0.10 * v_e.w, 0.025);
	float r = length(q);
	float a = atan(q.y, q.x + 0.00001);
	float fibres = 0.5 + 0.27 * sin(37.0 * a + 1.2 * sin(11.0 * a)) + 0.23 * sin(76.0 * a + 5.0 * r);
	float light = 1.0 - smoothstep(-0.7, 0.68, q.y);
	vec3 ink = vec3(0.016, 0.007, 0.018);
	vec3 col = mix(iris * 0.25, iris * 1.13 + vec3(0.09, 0.09, 0.048), light);
	col *= 1.0 + (fibres - 0.5) * 0.46 * (1.0 - smoothstep(0.014, 0.07, aa));
	col = mix(col, ink, smoothstep(0.76, 0.94, r));
	float size = clamp(pupil + surprised * 0.32, 0.0, 1.0);
	float w = mix(0.23, 0.73, sqrt(size));
	float pd = length(q / mix(vec2(w, 0.74), vec2(0.7), round_pupil));
	vec3 dark = mix(vec3(0.008, 0.003, 0.012), vec3(0.042, 0.027, 0.061), smoothstep(0.05, 0.8, q.y));
	col = mix(dark, col, smoothstep(0.97 - aa, 1.02 + aa, pd));
	col *= 0.52 + 0.48 * smoothstep(0.0, 0.54, upper - p.y);
	// Soft sky reflection and paired catchlights on the dome.
	float sky = smoothstep(0.03, 0.5, p.y - 0.23 * p.x * p.x) * (1.0 - smoothstep(0.45, 0.89, r));
	col += vec3(0.053, 0.093, 0.138) * sky;
	vec2 e = p - glance * 0.35;
	float glint = gleam(e, vec2(-0.3, 0.37), 0.165, aa) + 0.94 * gleam(e, vec2(-0.06, 0.535), 0.068, aa)
		+ 0.74 * gleam(e, vec2(0.35, -0.41), 0.082, aa);
	col = mix(col, vec3(1.0), glint);
	vec3 emission = col * 0.26 + vec3(glint) * 1.35;
	col = mix(col, ink, line);
	col = mix(col, lid_color * (0.78 + 0.22 * shape), lid);
	ALBEDO = col;
	EMISSION = emission * (1.0 - line) + col * lid * round_pupil * daylight * 0.32;
	ROUGHNESS = mix(0.32, 0.94, line);
	SPECULAR = mix(0.12, 0.08, line);
}
