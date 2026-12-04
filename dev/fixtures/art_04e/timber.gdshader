shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

uniform sampler2D dry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pressure : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fill = vec3(0.71, 0.72, 0.69);
uniform vec3 air : source_color = vec3(0.58, 0.64, 0.67);
uniform bool stone = false;
uniform float wet = 0.0;

varying vec3 metre;
varying vec3 local_point;
varying vec3 surface_face;
varying vec4 paint;

void vertex() {
	local_point = VERTEX;
	surface_face = NORMAL;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = COLOR;
}

void fragment() {
	vec2 fibre = UV;
	vec3 dry_ink = texture(dry, fibre).rgb;
	vec3 moss_ink = texture(moss, fibre).rgb;
	float edge = texture(pressure, fibre).r;
	if (stone) {
		vec3 w = pow(abs(normalize(surface_face)) + 0.014, vec3(4.8));
		w /= w.x + w.y + w.z;
		vec2 top = local_point.xz * 0.42;
		vec2 side = local_point.zy * vec2(0.46, 0.54) + vec2(0.27, 0.5);
		vec2 front = local_point.xy * vec2(0.44, 0.52) + vec2(0.65, 0.14);
		dry_ink = texture(dry, side).rgb * w.x + texture(dry, top).rgb * w.y + texture(dry, front).rgb * w.z;
		dry_ink *= vec3(0.84, 0.91, 0.97);
		moss_ink = texture(moss, top + 0.36).rgb;
		edge = texture(pressure, top).r;
	} else if (paint.a > 0.03) {
		// Moss-filled junctions use broad fixed coordinates. The bark
		// on either side keeps its own unrolled growth direction.
		vec2 cambium = vec2(local_point.x + 0.39 * local_point.z, local_point.y + 0.19 * local_point.z) * 0.49;
		vec3 junction = texture(moss, cambium + 0.31).rgb * vec3(0.86, 0.92, 0.94);
		dry_ink = mix(dry_ink, junction, smoothstep(0.03, 0.89, paint.a) * 0.80);
	}
	float stain = smoothstep(0.13, 0.65, paint.g + (edge - 0.5) * 0.52);
	float tight = 1.0 - paint.b * 0.44;
	float lifted = 0.99 + (edge - 0.5) * 0.85;
	vec3 timber = mix(dry_ink, moss_ink, stain * (stone ? 0.66 : 0.78));
	timber *= vec3(0.96, 0.98, 1.0) * (0.83 + 0.22 * paint.r) * lifted * tight;
	timber *= 1.0 - wet * (0.07 + stain * 0.09);
	float distance_ink = smoothstep(28.0, 56.0, distance(metre, CAMERA_POSITION_WORLD)) * 0.87;
	ALBEDO = timber * (1.0 - distance_ink * 0.67);
	EMISSION = timber * fill * (1.03 - distance_ink * 0.54) + air * distance_ink * (0.20 + fill * 0.19);
}

void light() {
	float hit = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += (0.10 + 0.90 * hit) * ATTENUATION * LIGHT_COLOR / PI * 1.35;
}
