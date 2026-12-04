uniform float night : hint_range(0, 1) = 0.0;

float speck(vec2 point) {
	vec3 position = fract(vec3(point.xyx) * 0.1031);
	position += dot(position, position.yzx + 33.33);
	return fract((position.x + position.y) * position.z);
}

float lamp(vec2 position, vec2 center, float size) {
	return 1.0 - smoothstep(0.3, size, length(position - center));
}

vec3 pigment_light(vec3 pigment, vec3 world, float depth) {
	vec3 ink = pigment * vec3(0.35, 0.43, 0.63) + vec3(0.033, 0.038, 0.059);
	float fire = max(max(lamp(world.xz, vec2(-8.6, -2.5), 5.1),
			lamp(world.xz, vec2(7.0, -4.7), 4.4)),
			max(lamp(world.xz, vec2(15.2, -3.8), 4.2),
			lamp(world.xz, vec2(-4.6, 7.0), 5.7)));
	float washed = 0.9 + 0.12 * sin(world.x * 2.12 + world.z * 0.46) * sin(world.z * 1.75 + world.x * 0.61);
	ink = mix(ink, pigment * vec3(0.94, 0.72, 0.47) + vec3(0.075, 0.030, 0.009),
			fire * 0.68 * washed * exp(-world.y * 0.18));
	float reflected = lamp(world.xz, vec2(-4.0, -8.2), 7.8);
	ink += vec3(0.042, 0.093, 0.127) * reflected * clamp(world.y * 0.29, 0.23, 0.88);
	vec3 colored = mix(pigment, ink, night);
	vec3 mist = mix(vec3(0.835, 0.832, 0.805), vec3(0.177, 0.234, 0.329), night);
	return mix(colored, mist, smoothstep(27.5, 52.0, depth) * 0.87);
}
