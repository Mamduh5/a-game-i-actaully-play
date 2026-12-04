shader_type spatial;
render_mode unshaded, cull_disabled;

#include "media.gdshaderinc"

uniform sampler2D illustration : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float breeze = 0.0;
uniform float phase = 0.0;
uniform float coverage : hint_range(0, 1) = 1.0;

varying vec3 world_position;
varying float view_depth;

void vertex() {
	float sway = sin(TIME * 2.45 + phase + UV.y * 4.0) + 0.38 * sin(TIME * 4.2 + phase);
	VERTEX.x += breeze * sway * pow(1.0 - UV.y, 1.75);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec4 plate = texture(illustration, UV);
	float tooth = speck(floor(UV * 430.0));
	if (plate.a < 0.43 || tooth > coverage) {
		discard;
	}
	ALBEDO = pigment_light(plate.rgb * tint.rgb, world_position, view_depth);
}
