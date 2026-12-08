shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "media.gdshaderinc"
varying vec3 world;
varying float depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	ALBEDO = page_light(COLOR.rgb * (1.0 - night * 0.37), world, depth);
	ALPHA = COLOR.a;
}
