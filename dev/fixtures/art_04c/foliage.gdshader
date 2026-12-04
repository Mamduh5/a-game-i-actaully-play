shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform float seconds = 0.0;
uniform float breeze = 0.06;

varying vec3 metre;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wind = sin(seconds * 1.64 + (root.x + root.z) * 0.38);
	float leaves = pow(1.0 - UV.y, 1.95);
	VERTEX.x += leaves * breeze * (wind + 0.31 * sin(seconds * 3.61 + UV.x * 5.0 + root.z));
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 physical = texture(pigment, UV);
	float air = 0.78 * smoothstep(30.0, 67.0, distance(CAMERA_POSITION_WORLD, metre));
	ALBEDO = mix(physical.rgb * vec3(0.94, 0.97, 0.92), vec3(0.68, 0.714, 0.70), air);
	ALPHA = physical.a;
	ALPHA_SCISSOR_THRESHOLD = 0.33;
}
