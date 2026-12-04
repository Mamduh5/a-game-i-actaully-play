shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float phase = 0.0;
uniform bool disk = true;
uniform vec4 ink : source_color = vec4(0.78, 0.30, 0.20, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float boundary = disk ? length(p) : max(abs(p.x), abs(p.y));
	float warmup = 1.0 - smoothstep(0.55, 0.91, phase);
	float width = max(fwidth(boundary), 0.013);
	float body = 1.0 - smoothstep(0.96 - width, 0.96 + width, boundary);
	float dark_rim = smoothstep(0.86, 0.91, boundary) * body;
	float outer_rim = smoothstep(0.917, 0.95, boundary) * body;
	float hatching = smoothstep(0.42, 0.85, sin((p.x + p.y * 0.72) * 105.0));
	float gauge = smoothstep(0.15, 0.55, phase) * smoothstep(0.71, 0.89, boundary);
	vec3 stroke = mix(ink.rgb, vec3(0.25, 0.13, 0.12), dark_rim * 0.85);
	ALBEDO = mix(stroke, vec3(1.0, 0.89, 0.70), outer_rim * 0.82);
	ALPHA = body * (0.14 + gauge * 0.25 + dark_rim * 0.65 + hatching * 0.065) * warmup;
}
