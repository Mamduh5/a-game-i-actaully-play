shader_type spatial;
render_mode unshaded, cull_disabled;
#include "media.gdshaderinc"

uniform sampler2D wash_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying float eye_distance;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye_distance = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float side = abs(UV.x * 2.0 - 1.0);
	float width = 0.49 + 0.08 * sin(world.z * 0.32);
	vec3 pigment = texture(wash_texture, vec2(0.13 + UV.x * width, world.z * 0.101)).rgb;
	float stain = dot(pigment, vec3(0.26, 0.50, 0.24));
	float current = smoothstep(0.31, 0.83, stain) * (0.89 + sin(world.z * 0.66 + UV.x * 4.0) * 0.1);
	vec3 stream = mix(vec3(0.125, 0.268, 0.304), vec3(0.496, 0.665, 0.648), current);
	stream += (pigment - vec3(stain)) * 0.27;
	stream = mix(stream, vec3(0.268, 0.395, 0.365), smoothstep(0.66, 1.0, side) * 0.52);
	float fold = sin(world.z * 5.9 - art_time * 2.48 + sin(UV.x * 10.0 + world.z * 0.69) * 1.02);
	float gaps = sin(UV.x * 28.0 + world.z * 1.45) * sin(world.z * 1.09 - art_time * 0.28);
	float ripple = smoothstep(0.91, 0.99, fold) * smoothstep(-0.16, 0.70, gaps);
	float sill = exp(-abs(world.z + 5.68) * 2.45);
	float aerated = (1.0 - smoothstep(-5.5, -3.0, world.z)) * smoothstep(-5.75, -5.14, world.z);
	float feather = smoothstep(0.04, 0.65, sin(UV.x * 31.0 + world.z * 1.5 + art_time));
	float under_bridge = exp(-abs(world.z + 2.35) * 0.77) * (1.0 - smoothstep(0.37, 0.83, side));
	float foam = sill * (0.51 + 0.28 * feather) + (aerated + under_bridge * 0.65) * ripple * 0.75;
	float edge = smoothstep(0.80, 0.96, side) * (1.0 - smoothstep(0.94, 1.0, side));
	float dries = smoothstep(0.42, 0.81, sin(world.z * 8.9 + side * 58.0 + art_time * 0.48));
	stream = mix(stream, vec3(0.780, 0.851, 0.793), clamp(foam + ripple * 0.23 + edge * dries * 0.48, 0.0, 0.86));
	stream -= 0.063 * edge * step(0.83, grit(floor(world.xz * 49.0)));
	ALBEDO = page_light(stream, world, eye_distance) + vec3(0.036, 0.086, 0.093) * night;
}
