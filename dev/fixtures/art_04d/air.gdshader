shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float seconds = 0.0;
uniform float amount = 0.0;
uniform int kind = 0;
uniform vec3 pigment : source_color = vec3(0.80, 0.84, 0.78);

varying float grain;

void vertex() {
	grain = INSTANCE_CUSTOM.r;
	float age = fract(grain + seconds * (kind == 0 ? 0.77 + grain * 0.39 : 0.08 + grain * 0.19));
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 offset;
	if (kind == 0) {
		offset = vec3(VERTEX.y * scale.y * 0.24 + (age - 0.5) * 1.13, (1.0 - age) * 5.6, (age - 0.5) * 1.3);
	} else if (kind == 1) {
		offset = vec3(sin(age * 6.283 + grain * 3.2) * 0.71, age * 1.76, 0.0);
	} else {
		offset = vec3((age - 0.5) * 5.10 + VERTEX.y * scale.y * 0.92, 0.09 + sin(age * 3.14159) * 0.52, 0.0);
	}
	VERTEX += offset / max(vec3(0.001), scale);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = 1.0 - smoothstep(0.03, 1.0, length(p));
	float k = sin((p.x * 4.0 + p.y) * 2.9 + grain * 7.2);
	float life = kind == 0 ? 0.95 : 0.62 + 0.38 * sin(seconds * 1.31 + grain * 28.0);
	ALBEDO = pigment;
	ALPHA = amount * life * edge * (0.72 + k * 0.18) * (kind == 0 ? 0.63 : 0.51);
}
