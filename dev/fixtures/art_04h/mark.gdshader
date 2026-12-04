shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "media.gdshaderinc"

varying vec3 world_position;
varying float view_depth;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	ALBEDO = pigment_light(COLOR.rgb, world_position, view_depth);
	ALPHA = COLOR.a;
}
