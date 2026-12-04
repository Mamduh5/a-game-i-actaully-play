shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D strands : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D wash : source_color, filter_linear_mipmap, repeat_enable;
uniform float seconds = 0.0;
uniform float offset = 0.0;
uniform float opacity = 1.0;

void fragment() {
	float t = seconds + offset;
	vec2 at = UV;
	at.x += 0.013 * sin(UV.y * 12.0 - t * 2.9);
	vec4 paint = texture(strands, at);
	float run = texture(wash, vec2(UV.x * 4.05 + offset, UV.y * 1.45 - t * 0.77)).g;
	float slower = texture(wash, vec2(UV.x * 3.0, UV.y * 2.3 - t * 0.49)).r;
	float gaps = smoothstep(0.31, 0.61, run + slower * 0.39);
	float fibres = smoothstep(0.29, 0.60, run + slower * 0.24);
	ALBEDO = mix(paint.rgb * vec3(0.77, 0.85, 0.88), paint.rgb, min(1.0, 0.2 + fibres));
	ALPHA = paint.a * (0.47 + 0.52 * gaps) * opacity * (1.0 - smoothstep(0.96, 1.0, UV.y));
}
