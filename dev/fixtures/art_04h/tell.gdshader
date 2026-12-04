shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float progress : hint_range(0, 1) = 0.0;
uniform bool strike = false;
uniform bool lane = false;

void fragment() {
	vec2 sample_at = UV * 2.0 - 1.0;
	float r = lane ? max(abs(sample_at.y), pow(abs(sample_at.x), 6.0)) : length(sample_at);
	float outer = 1.0 - smoothstep(0.977, 1.0, r);
	float contour = smoothstep(0.901, 0.961, r) * outer;
	float bright = smoothstep(0.948, 0.970, r) * (1.0 - smoothstep(0.977, 1.0, r));
	float fill = 1.0 - smoothstep(progress - 0.035, progress + 0.021, r);
	float graphite = step(0.79, fract((sample_at.x - sample_at.y * 0.71) * 29.0));
	vec3 crimson = vec3(0.54, 0.135, 0.135);
	ALBEDO = mix(crimson, vec3(1.0, 0.795, 0.633), max(bright, float(strike) * 0.78));
	ALPHA = outer * (0.10 + 0.13 * graphite * fill + 0.14 * fill + float(strike) * 0.39);
	ALPHA = max(ALPHA, contour * 0.97);
}
