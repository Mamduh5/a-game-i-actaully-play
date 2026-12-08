shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float opacity : hint_range(0, 1) = 0.60;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.128, 0.141, 0.178);
	ALPHA = (1.0 - smoothstep(0.19, 0.98, radius)) * opacity;
}
