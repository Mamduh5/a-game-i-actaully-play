shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_enable;
uniform float seconds = 0.0;
uniform float opacity = 1.0;
uniform float spread = 1.0;

void fragment() {
	vec2 flow = vec2(0.018 * sin(UV.y * 10.0 + seconds * 2.7),
		0.019 * sin(UV.x * 11.1 - seconds * 1.6));
	vec2 at = (UV - 0.5) / spread + 0.5 + flow;
	vec4 paint = texture(plate, at);
	float drag = texture(pigment, vec2(UV.x * 1.33, UV.y * 1.60 - seconds * 0.29)).g;
	ALBEDO = paint.rgb;
	ALPHA = paint.a * opacity * (0.48 + drag * 0.67);
}
