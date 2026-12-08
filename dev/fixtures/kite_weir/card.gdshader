shader_type spatial;
render_mode unshaded, cull_disabled;
#include "media.gdshaderinc"

uniform sampler2D illustration : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float breeze = 0.0;
uniform float phase = 0.0;
uniform float coverage : hint_range(0, 1) = 1.0;
uniform float figure_readability = 0.0;
uniform float figure_hit = 0.0;
uniform float figure_fade = 1.0;
uniform bool rooted = false;
varying vec3 world;
varying float depth;

void vertex() {
	float gust = sin(art_time * 2.36 + phase + UV.y * 4.2) + 0.28 * sin(art_time * 4.1 + phase);
	VERTEX.x += breeze * gust * pow(1.0 - UV.y, 1.67);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec4 drawing = texture(illustration, UV);
	if (drawing.a < 0.43 || grit(floor(UV * 440.0)) > min(coverage, figure_fade)) {
		discard;
	}
	vec3 pigment = drawing.rgb * tint.rgb;
	float root_ink = 1.0 - smoothstep(0.57, 0.99, UV.y) * 0.27 * float(rooted);
	vec3 ink = page_light(pigment * root_ink, world, depth);
	float lifting = figure_readability * night;
	ink = mix(ink, vec3(0.29, 0.32, 0.37) + pigment * vec3(0.54, 0.57, 0.60), lifting);
	ALBEDO = mix(ink, vec3(0.91, 0.62, 0.45), figure_hit * 0.58);
}
