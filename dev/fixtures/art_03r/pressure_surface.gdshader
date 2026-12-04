shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D graphite : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D impression : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 impression_center = vec2(5.9, 3.45);
uniform vec2 impression_size = vec2(6.4, 2.65);
uniform float compressed = 1.0;

varying vec3 metre;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 floor_uv = metre.xz * 0.137;
	vec3 fibre = texture(paper, floor_uv).rgb;
	vec3 crossed_fibre = texture(paper, vec2(-floor_uv.y, floor_uv.x) * 1.61 + 0.37).rgb;
	vec3 ivory = mix(vec3(0.92, 0.915, 0.90), mix(fibre, crossed_fibre, 0.22), 0.84);
	float surface_drift = sin(metre.x * 0.49 + metre.z * 0.25) * sin(metre.z * 0.36);
	float paper_tooth = dot(fibre - vec3(0.934, 0.880, 0.837), vec3(0.27, 0.60, 0.13));
	ivory = ivory * (0.988 + surface_drift * 0.018) + vec3(paper_tooth * 0.37);

	// The grain runs through the mass at a fixed world scale.
	vec2 cut_uv = vec2(metre.z * 0.39 + metre.x * 0.18, metre.y * 0.48 - metre.x * 0.23);
	vec3 rubbed = texture(graphite, cut_uv).rgb;
	float bedding = sin(metre.y * 6.7 + metre.x * 1.9 + sin(metre.z * 0.52) * 1.4);
	vec3 pressure = mix(vec3(0.17, 0.17, 0.17), rubbed, 0.77) * (0.95 + bedding * 0.094);
	vec3 surface = mix(ivory, pressure, COLOR.r * compressed);

	vec2 impression_uv = (metre.xz - impression_center) / impression_size + vec2(0.5);
	vec4 pigment = texture(impression, impression_uv);
	float on_floor = 1.0 - smoothstep(0.0, 0.08, abs(metre.y));
	surface = mix(surface, pigment.rgb, on_floor * pigment.a * 0.89);

	float distance_haze = smoothstep(30.0, 79.0, distance(metre, CAMERA_POSITION_WORLD));
	ALBEDO = mix(surface, vec3(0.88, 0.87, 0.85), distance_haze * 0.90) * 0.83;
	// Keep the pale fibre in range while still receiving the ridge's cast shadow.
	EMISSION = ALBEDO * 0.79;
}

void light() {
	float incidence = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += incidence * ATTENUATION * LIGHT_COLOR / PI;
}
