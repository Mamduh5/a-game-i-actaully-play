shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform float width_m = 2.0;
uniform float length_m = 5.0;
uniform float radius_m = 0.9;
uniform float pulse = 0.0;
uniform float night = 0.0;
uniform vec4 stroke : source_color = vec4(0.89, 0.52, 0.32, 1.0);

void fragment() {
	float pad = 0.5 * width_m;
	vec2 position = vec2((UV.x - 0.5) * width_m, UV.y * length_m - pad);
	float runway = max(0.0, length_m - width_m);
	float edge_distance = length(vec2(position.x, position.y - clamp(position.y, 0.0, runway))) - radius_m;
	float line = fwidth(edge_distance) * 0.66;
	float outer = 1.0 - smoothstep(0.04 - line, 0.07 + line, edge_distance);
	float inner = 1.0 - smoothstep(-0.064 - line, -0.040 + line, edge_distance);
	float margin = max(0.0, outer - inner);
	float nib = max(0.0, margin - smoothstep(0.022, 0.067, abs(edge_distance + 0.007)));
	float wash = 0.86 + 0.14 * sin(position.y * 27.0 + position.x * 15.0);
	float warning = clamp(pulse, 0.0, 1.0);
	float after = 1.0 - smoothstep(1.0, 1.18, pulse);
	float dash = 0.0;
	if (runway > 0.0) {
		float tip = abs(fract(position.y * 0.78 - warning * 1.18 - abs(position.x) * 0.56) - 0.5);
		dash = (1.0 - smoothstep(0.06, 0.12, tip)) * (1.0 - smoothstep(0.18, radius_m * 0.86, abs(position.x)));
	}
	vec3 ink = mix(stroke.rgb, vec3(0.25, 0.13, 0.10), nib * 0.84);
	ink = mix(ink, vec3(1.0, 0.92, 0.73), (margin - nib) * (0.80 + night * 0.15) + dash * 0.18);
	ALBEDO = ink;
	ALPHA = (inner * (0.17 + 0.25 * warning + dash * 0.28) * wash + margin * 0.93) * after;
}
