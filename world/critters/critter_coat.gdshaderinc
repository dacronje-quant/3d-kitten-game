// What the critters' skin and the shells of fur over it have in common.

float grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.103, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z) - 0.5;
}

// Follow the coat away from the centre of the face. Use two lengths of
// tapered locks. The fine layer fades first as the animal recedes.
float nap(vec3 p, float pixel) {
	p.x *= 1.0 + 0.38 * p.y;
	p.z -= 0.41 * p.y;
	p.xz += sin(p.y * 17.0 + p.zx * 8.0) * 0.003;
	vec3 lock = p * vec3(71.0, 17.0, 66.0);
	float w = fract(lock.y);
	float low = mix(grain(floor(lock)), grain(floor(lock) + vec3(0.0, 1.0, 0.0)), smoothstep(0.0, 1.0, w));
	float hair = grain(floor(p * vec3(208.0, 31.0, 181.0)));
	return low * 0.19 * (1.0 - smoothstep(0.005, 0.021, pixel))
		+ hair * 0.26 * (1.0 - smoothstep(0.002, 0.009, pixel));
}

// How long the fur stands: all of it close by, none far away. It goes by how big the
// animal is in the picture, so a mouse loses it sooner than an elephant.
float fur_near(mat4 to_view, mat4 lens, mat4 to_world) {
	float dist = length(to_view[3].xyz) / abs(lens[1][1]);
	return 1.0 - smoothstep(4.5, 7.5, dist / length(to_world[1].xyz));
}

vec3 coat_lit(vec3 col, float top, float sheen) {
	vec3 shade = mix(vec3(0.48, 0.41, 0.50), vec3(0.99, 0.96, 0.94), top);
	return col * shade + (col * 0.20 + vec3(0.038, 0.041, 0.065)) * sheen;
}
