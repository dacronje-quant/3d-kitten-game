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
	// Distance to the rounded corner, including points just outside the iris.
	float shape = sqrt(max(0.0, 1.0 - p.x * p.x));
	shape *= 1.0 - almond * (0.24 + 0.29 * p.x * p.x);
	float upper = tilt + shape * (0.91 - 0.7 * sleepy + 0.09 * surprised);
	float lower = tilt - shape * (0.86 + 0.08 * surprised);
	float shut = mix(0.20 - 0.51 * p.x * p.x, -0.20 + 0.21 * p.x * p.x, blink);
	float closed = max(happy, blink);
	upper = mix(upper, shut, closed);
	lower = mix(lower, shut, closed);
	float edge = max(p.y - upper, lower - p.y);
	// The vertical lid distances tend to infinity in slope at the corners.
	// Blend into a radial distance there so the eyeliner keeps its width.
	float side = smoothstep(0.74, 0.97, abs(p.x)) * (1.0 - closed);
	float corner = length(vec2(p.x, (p.y - tilt) / (0.88 - 0.35 * almond))) - 1.0;
	edge = mix(edge, corner, side * (1.0 - sleepy));
	edge = max(edge, abs(p.x) - 1.0);
	float lash = mix(0.044, 0.092, smoothstep(-0.3, 0.4, p.y)) * (1.0 - closed * p.x * p.x);
	float lid = smoothstep(lash - aa, lash + aa, edge);
	float line = smoothstep(-0.044 - aa, -0.044 + aa, edge);

	vec2 q = p - glance + vec2(0.074 * v_e.w, 0.003);
	float r = length(q);
	float a = atan(q.y, q.x + 0.00001);
	float fibres = 0.5 + 0.27 * sin(37.0 * a + 1.2 * sin(11.0 * a)) + 0.23 * sin(76.0 * a + 5.0 * r);
	float light = 1.0 - smoothstep(-0.79, 0.45, q.y + 0.19 * q.x * q.x);
	vec3 ink = vec3(0.016, 0.007, 0.018);
	// Warm inner fibres, a pool of refracted light below the pupil and a dark limbal ring.
	vec3 col = mix(iris * 0.135, iris * 0.95 + vec3(0.065, 0.052, 0.031), light);
	float arc = 1.0 - smoothstep(0.025, 0.22, abs(r - 0.715));
	col += light * arc * (iris * vec3(0.22, 0.32, 0.38) + vec3(0.066, 0.079, 0.059));
	col *= 1.0 + (fibres - 0.5) * 0.63 * (1.0 - smoothstep(0.014, 0.07, aa));
	col = mix(col, ink, smoothstep(0.75, 0.94, r));
	float size = clamp(pupil + surprised * 0.32, 0.0, 1.0);
	float w = mix(0.22, 0.725, sqrt(size));
	float pd = length(q / mix(vec2(w, 0.66), vec2(0.675), round_pupil));
	vec3 dark = mix(vec3(0.008, 0.003, 0.012), vec3(0.042, 0.027, 0.061), smoothstep(0.05, 0.8, q.y));
	col = mix(col, iris * vec3(1.1, 0.82, 0.52), (1.0 - smoothstep(1.02, 1.18, pd)) * 0.38);
	col = mix(dark, col, smoothstep(0.965 - aa, 1.04 + aa, pd));
	col *= 0.52 + 0.48 * smoothstep(0.0, 0.54, upper - p.y);
	// Soft sky reflection and paired catchlights on the dome.
	float sky = smoothstep(-0.02, 0.15, p.y - 0.55 * p.x * p.x);
	sky *= 1.0 - smoothstep(0.31, 0.89, length(p - vec2(-0.07, 0.08)));
	col += vec3(0.049, 0.081, 0.14) * sky;
	float bounce = 1.0 - smoothstep(0.02, 0.14, abs(r - 0.745));
	col += vec3(0.14, 0.16, 0.15) * bounce * smoothstep(0.43, 0.73, -q.y);
	vec2 e = p - glance * 0.35;
	float glint = gleam(e, vec2(-0.29, 0.355), 0.161, aa) + 0.94 * gleam(e, vec2(-0.038, 0.494), 0.060, aa)
		+ 0.62 * gleam(e, vec2(0.378, -0.39), 0.064, aa);
	col += vec3(0.12, 0.16, 0.24) * gleam(e, vec2(-0.29, 0.355), 0.16, 0.18);
	col = mix(col, vec3(1.0), glint);
	vec3 emission = col * 0.23 + vec3(glint) * 1.28;
	col = mix(col, ink, line);
	col = mix(col, lid_color * (0.78 + 0.22 * shape), lid);
	ALBEDO = col;
	EMISSION = emission * (1.0 - line) + col * lid * round_pupil * daylight * 0.32;
	ROUGHNESS = mix(0.32, 0.94, line);
	SPECULAR = mix(0.12, 0.08, line);
}
