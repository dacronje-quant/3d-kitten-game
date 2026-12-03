// How Rapunzel's hair moves: it hangs from the railing to the ground and sways in the wind,
// and its first bit goes wherever her head goes. Keep `sway` the same as Rapunzel.sway().

uniform float now = 0.0;          // seconds (from the script, so a cat riding it stays on it)
uniform vec2 hang = vec2(-1000.0, -999.0); // the heights the hanging part ends and begins at
uniform mat4 head = mat4(1.0);    // how her head has moved since the hair was made

vec3 sway(float y) {
	float u = clamp((hang.y - y) / (hang.y - hang.x), 0.0, 1.0);
	float k = 4.0 * u * (1.0 - u);
	return vec3(
		k * (0.42 * sin(now * 0.83 - u * 5.0) + 0.13 * sin(now * 1.9 - u * 11.0 + 1.3)), 0.0,
		k * (0.24 * sin(now * 0.61 - u * 4.0 + 2.0) + 0.09 * sin(now * 1.5 - u * 9.0 + 0.4)));
}

// Where the camera comes close the hair gets thinner, like a straw that is squeezed.
vec3 make_room(vec3 v, vec4 middle, vec3 eye, mat4 model) {
	if (middle.w <= 0.0) {
		return v;
	}
	float d = distance(eye, (model * vec4(middle.xyz + sway(middle.y), 1.0)).xyz) - middle.w;
	return mix(middle.xyz, v, smoothstep(0.2, 1.5, d));
}
