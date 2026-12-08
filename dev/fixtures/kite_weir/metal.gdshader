shader_type spatial;
render_mode unshaded, cull_disabled;
#include "media.gdshaderinc"
varying vec3 world;
varying vec3 normal_at;
varying float depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_at = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float h = sin(world.x * 23.4 + world.y * 43.0 - world.z * 54.0);
	float tarnish = sin(world.x * 4.21 + world.y * 3.11) * sin(world.y * 10.9 + world.z * 4.19);
	float light = max(0.0, dot(normal_at, normalize(vec3(-0.47, 0.85, 0.27))));
	vec3 copper = COLOR.rgb * (0.76 + light * 0.36) + vec3(0.033);
	copper = mix(copper, vec3(0.38, 0.46, 0.366), smoothstep(0.45, 0.91, tarnish) * 0.60);
	copper -= step(0.78, h) * step(0.55, tarnish) * 0.049;
	ALBEDO = page_light(copper, world, depth);
}
