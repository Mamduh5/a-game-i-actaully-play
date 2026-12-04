shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_bed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wet_slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float erase_roof = 0.0;
uniform vec3 reveal_eye;

varying vec3 metre;
varying vec3 world_normal;
varying vec4 paint;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	paint = COLOR;
}

void fragment() {
	if (erase_roof > 0.0) {
		// Stable ordered coverage while the near part of the roof withdraws.
		vec3 frame = (VIEW_MATRIX * vec4(metre, 1.0)).xyz;
		vec3 target = (VIEW_MATRIX * vec4(reveal_eye, 1.0)).xyz;
		vec2 difference = 25.0 * (frame.xy / max(-frame.z, 0.15) - target.xy / max(-target.z, 0.15));
		float opening = 1.0 - smoothstep(1.7, 2.55, length(difference * vec2(1.0, 0.9)));
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (grain < erase_roof * opening) {
			discard;
		}
	}
	vec2 floor_uv = metre.xz * 0.17;
	float fibre = 0.962 + 0.020 * sin(metre.z * 0.59 + metre.x * 0.27)
		* sin(metre.x * 0.47 - metre.z * 0.20);
	vec3 laid = texture(paper, floor_uv * 0.70).rgb * fibre;
	vec3 clay = texture(soil, floor_uv * 0.78 + vec2(0.28, 0.61)).rgb;
	vec3 plane = texture(slate_bed, floor_uv * 0.97 + vec2(0.27, 0.01)).rgb;
	vec2 face_x = vec2(metre.z * 0.28, metre.y * 0.37 + metre.z * 0.031);
	vec2 face_z = vec2(metre.x * 0.28, metre.y * 0.37 - metre.x * 0.035);
	float face_blend = smoothstep(-0.37, 0.37, abs(world_normal.z) - abs(world_normal.x));
	vec3 dry_cut = mix(texture(slate_face, face_x).rgb, texture(slate_face, face_z).rgb, face_blend);
	vec3 wet_cut = mix(texture(wet_slate, face_x * 1.41 + 0.21).rgb,
		texture(wet_slate, face_z * 1.41 + 0.12).rgb, face_blend);
	float slope = 1.0 - smoothstep(0.54, 0.91, abs(world_normal.y));
	float seam = 0.5 + 0.5 * sin(metre.y * 8.25 + metre.x * 1.05 + metre.z * 0.69
		+ 0.53 * sin(metre.z * 1.50));
	dry_cut *= 0.85 + 0.18 * smoothstep(0.06, 0.48, seam);
	vec3 underlay = mix(plane, dry_cut, slope);
	underlay = mix(underlay, clay, paint.g * 0.87);
	vec3 surface = mix(underlay, laid, paint.r * (1.0 - 0.71 * slope));
	surface = mix(surface, wet_cut * 0.91, clamp(paint.b * 0.87, 0.0, 1.0));
	float air = 0.92 * smoothstep(27.0, 73.0, distance(CAMERA_POSITION_WORLD, metre));
	vec3 atmosphere = vec3(0.71, 0.735, 0.73);
	ALBEDO = mix(surface, atmosphere, air) * paint.a;
	EMISSION = ALBEDO * mix(0.68, 0.98, air);
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
