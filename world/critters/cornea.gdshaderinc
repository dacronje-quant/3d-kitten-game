float disc(vec2 v, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, length(v));
}

// Paired reflections, the upper lid shadow and a pool of light under the pupil.
vec3 cornea(vec2 p, vec3 iris, float bead, float aa, out float shine) {
	float d = length(p);
	float lower = smoothstep(-0.4, 0.78, -p.y);
	float angle = atan(p.y, p.x + 0.00001);
	float fibres = sin(angle * 41.0 + sin(angle * 13.0) * 2.0 + d * 4.0);
	fibres *= 1.0 - smoothstep(0.014, 0.085, aa);
	vec3 ink = vec3(0.014, 0.006, 0.017);
	float value = max(iris.r, max(iris.g, iris.b));
	vec3 hue = mix(vec3(0.24, 0.13, 0.065), iris / max(0.15, value), smoothstep(0.003, 0.13, value));
	vec3 c = hue * (0.14 + 0.92 * lower) * (1.0 + 0.16 * fibres);
	float arc = 1.0 - smoothstep(0.01, 0.16, abs(d - 0.71));
	c += (vec3(0.17, 0.17, 0.125) + 0.19 * hue) * lower * arc;
	c = mix(c, ink, smoothstep(0.80, 0.93, d));
	vec3 pupil = mix(vec3(0.008, 0.002, 0.014), vec3(0.045, 0.028, 0.065), smoothstep(0.05, 0.72, p.y));
	c = mix(c, pupil, disc(p * vec2(1.03, 0.98), 0.58 + 0.10 * bead, aa));
	c += vec3(0.056, 0.093, 0.157) * smoothstep(-0.04, 0.19, p.y - 0.53 * p.x * p.x)
		* (1.0 - smoothstep(0.36, 0.88, length(p)));
	shine = disc(p - vec2(-0.285, 0.325), 0.18, aa)
		+ 0.9 * disc(p - vec2(-0.014, 0.463), 0.067, aa)
		+ 0.72 * disc(p - vec2(0.34, -0.36), 0.071, aa);
	c += vec3(0.09, 0.13, 0.19) * disc(p - vec2(-0.285, 0.325), 0.18, 0.19);
	return mix(c, vec3(0.94, 0.98, 1.0), shine);
}
