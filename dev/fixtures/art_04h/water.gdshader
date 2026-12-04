shader_type spatial;
render_mode unshaded, cull_disabled;

#include "media.gdshaderinc"

uniform sampler2D watercolor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_position;
varying float view_depth;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 p = world_position.xz;
	float side = abs(UV.x * 2.0 - 1.0);
	vec3 tide = texture(watercolor, vec2(UV.x * 0.53 + sin(p.y * 0.28) * 0.09, p.y * 0.074)).rgb;
	vec3 pigment = mix(tide, vec3(0.19, 0.39, 0.56), 0.30 + side * 0.16);
	float trail = sin(p.y * 4.5 - TIME * 1.55 + sin(UV.x * 9.0 + p.y * 0.41) * 1.08);
	float gaps = sin(UV.x * 24.0 + p.y * 1.4) * sin(p.y * 1.03 - TIME * 0.23);
	float wake = smoothstep(0.91, 0.992, trail) * smoothstep(-0.23, 0.47, gaps);
	float shore = smoothstep(0.60, 0.82, side) * (1.0 - smoothstep(0.82, 0.96, side));
	float rings = smoothstep(0.55, 0.81, sin(side * 57.0 + p.y * 0.44 + TIME * 0.22));
	float marks = speck(floor(p * vec2(50.0, 37.0)));
	pigment = mix(pigment, vec3(0.905, 0.931, 0.872), wake * 0.44 + rings * shore * 0.30);
	pigment = mix(pigment, vec3(0.17, 0.33, 0.47), step(0.93, marks) * shore * 0.45);
	vec3 result = pigment_light(pigment, world_position, view_depth);
	ALBEDO = result + vec3(0.055, 0.122, 0.177) * night * (0.27 + wake * 0.42);
}
