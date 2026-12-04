shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float phase : hint_range(0, 1) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x) + 3.141593;
	float edge = abs(length(p) - 0.76 + 0.028 * sin(a * 12.0));
	float lead = phase * 2.5 + 0.27;
	float motion = smoothstep(lead - 1.3, lead - 0.77, a) * (1.0 - smoothstep(lead, lead + 0.08, a));
	float stroke = 1.0 - smoothstep(0.015, 0.13, edge);
	ALBEDO = mix(vec3(0.26, 0.45, 0.51), vec3(0.934, 0.964, 0.837), 1.0 - smoothstep(0.002, 0.06, edge));
	ALPHA = stroke * motion * (1.0 - phase * 0.57);
}
