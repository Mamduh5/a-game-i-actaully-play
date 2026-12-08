uniform float night : hint_range(0, 1) = 0.0;
uniform int day_treatment = 1;
uniform float art_time = 0.0;

float grit(vec2 p) {
	vec3 h = fract(p.xyx * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float lantern(vec2 p, vec2 center, float reach) {
	return 1.0 - smoothstep(0.25, reach, length(p - center));
}

vec3 page_light(vec3 pigment, vec3 world, float distance_to_eye) {
	vec3 moon = pigment * vec3(0.36, 0.52, 0.65) + vec3(0.073, 0.083, 0.113);
	float lamp = max(max(lantern(world.xz, vec2(-8.6, -2.5), 4.5),
			lantern(world.xz, vec2(7.0, -4.7), 4.5)),
			max(lantern(world.xz, vec2(15.2, -3.8), 4.7),
			lantern(world.xz, vec2(-4.6, 7.0), 4.9)));
	float step_light = sin(world.x * 1.18 + world.z * 0.75) * sin(world.z * 1.72);
	float level = 1.0 - smoothstep(0.0, 5.0, world.y);
	moon = mix(moon, pigment * vec3(1.19, 1.01, 0.77) + vec3(0.10, 0.046, 0.017),
			lamp * (0.69 + step_light * 0.1) * level);
	float sail_bounce = lantern(world.xz, vec2(-3.5, -6.45), 5.2);
	moon += sail_bounce * smoothstep(0.5, 3.0, world.y) * vec3(0.036, 0.080, 0.097);
	vec3 value = mix(pigment, moon, night);
	vec3 mist = mix(vec3(0.817, 0.821, 0.765), vec3(0.252, 0.307, 0.355), night);
	float depth = smoothstep(28.0, 58.0, distance_to_eye);
	float veil = day_treatment == 2 ? night * 0.78 : mix(day_treatment == 0 ? 0.78 : 0.56, 0.78, night);
	return mix(value, mist, depth * veil);
}
