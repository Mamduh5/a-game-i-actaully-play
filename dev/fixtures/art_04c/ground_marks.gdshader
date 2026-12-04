shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled, depth_draw_never;

uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform float strength = 0.82;

void fragment() {
	vec4 mark = texture(plate, UV);
	vec2 fade = smoothstep(vec2(0.0), vec2(0.055), UV) * (1.0 - smoothstep(vec2(0.945), vec2(1.0), UV));
	ALBEDO = mark.rgb * 0.98;
	EMISSION = ALBEDO * 0.68;
	ALPHA = mark.a * strength * fade.x * fade.y;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
