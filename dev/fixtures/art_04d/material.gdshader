shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_layer : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D deposits : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fill = vec3(0.70, 0.70, 0.67);
uniform vec3 air : source_color = vec3(0.60, 0.63, 0.59);
uniform vec3 tone = vec3(1.0);
uniform float tiling = 0.27;
uniform float surface_blend = 0.0;
uniform int ground_kind = -1;
uniform float metal = 0.0;
uniform float wet = 0.0;
uniform float threshold = 0.0;
uniform float roof_reveal = 0.0;
uniform vec3 traveler = vec3(0.0);

varying vec3 metre;
varying vec3 axis;
varying vec3 blend;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	blend = COLOR.rgb;
}

void fragment() {
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (roof_reveal > 0.0 && distance(metre, CAMERA_POSITION_WORLD) < distance(traveler, CAMERA_POSITION_WORLD)) {
		vec3 point = (VIEW_MATRIX * vec4(metre, 1.0)).xyz;
		vec3 target = (VIEW_MATRIX * vec4(traveler, 1.0)).xyz;
		vec2 opening = point.xy / max(0.4, -point.z) - target.xy / max(0.4, -target.z);
		if (grain < roof_reveal * (1.0 - smoothstep(0.043, 0.106, length(opening)))) {
			discard;
		}
	}
	vec3 weights = pow(abs(normalize(axis)), vec3(5.0));
	weights /= max(0.001, weights.x + weights.y + weights.z);
	vec3 at = metre * tiling;
	vec3 albedo = texture(stone, at.zy + vec2(0.31, 0.46)).rgb * weights.x
		+ texture(stone, at.xz).rgb * weights.y + texture(stone, at.xy + 0.17).rgb * weights.z;
	vec2 floor_uv = metre.xz * tiling;
	vec3 fibres = texture(light_layer, floor_uv * 0.86 + 0.13).rgb;
	vec3 soil = texture(deposits, floor_uv * 0.91 + 0.27).rgb;
	float seams = texture(light_layer, floor_uv * 1.34 + 0.17).g;
	if (threshold > 0.0) {
		float fragment_height = metre.y + sin(metre.x * 2.39 + metre.z) * 0.31;
		float ink = 1.0 - smoothstep(0.52, threshold, fragment_height);
		float hatching = 0.5 + 0.5 * sin((metre.x * 1.19 + metre.y + metre.z * 0.33) * 46.0);
		if (grain > max(ink * (0.38 + hatching * 0.55), 0.0)) {
			discard;
		}
	}
	float borders = smoothstep(0.12, 0.87, clamp(blend.r + (seams - 0.48) * 0.27, 0.0, 1.0));
	vec3 layered = mix(mix(albedo, soil, min(0.85, blend.g)), fibres, borders);
	layered *= 1.0 - wet * blend.b * (0.08 + (1.0 - seams) * 0.16);
	float wash = 0.5 + 0.5 * sin(metre.x * 0.27 - metre.z * 0.19 + sin(metre.z * 0.33))
		* cos(metre.x * 0.38 + metre.z * 0.14);
	if (ground_kind == 0) {
		layered = mix(layered * vec3(0.94, 1.02, 1.02), vec3(0.76, 0.73, 0.65), borders * (0.16 + wash * 0.23));
		layered *= 0.87 + wash * 0.23;
	} else if (ground_kind == 1) {
		layered *= 0.85 + wash * 0.19;
		float inlay = 1.0 - smoothstep(0.007, 0.026, abs(abs(metre.x - 0.43) - 3.34));
		inlay += 0.45 * (1.0 - smoothstep(0.008, 0.032, abs(abs(metre.x - 0.43) - 3.56)));
		layered = mix(layered, layered * vec3(1.55, 1.23, 0.92), clamp(inlay, 0.0, 1.0) * (1.0 - smoothstep(5.0, 7.0, metre.z)));
	} else if (ground_kind == 2) {
		float z = metre.z;
		float edge = abs(metre.x + 6.5 - sin(z * 0.21 + 0.42) * 2.0 - sin(z * 0.087 - 0.4) * 1.35);
		float bed = 1.0 - smoothstep(1.23, 2.90, edge + (seams - 0.5) * 0.40);
		float flake = smoothstep(0.62, 0.85, seams * 0.69 + wash * 0.31);
		vec3 unworked = mix(vec3(0.72, 0.68, 0.64), vec3(0.93, 0.87, 0.77), wash);
		layered = mix(layered * vec3(1.01, 0.96, 0.92), unworked, borders * (0.32 + wash * 0.25));
		layered = mix(layered, soil * vec3(0.66, 0.69, 0.74), bed * (0.60 + flake * 0.21));
		layered *= 1.0 - blend.g * 0.17;
	}
	float range = 0.84 * smoothstep(27.0, 64.0, distance(metre, CAMERA_POSITION_WORLD));
	ALBEDO = mix(mix(albedo, layered, surface_blend) * tone * 0.92, air, range);
	EMISSION = ALBEDO * mix(fill, max(fill, vec3(0.54)), range);
	ROUGHNESS = mix(0.93, 0.31, metal);
}

void light() {
	float incidence = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += incidence * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_ray = normalize(LIGHT + VIEW);
	float shine = pow(max(dot(NORMAL, half_ray), 0.0), mix(19.0, 42.0, metal));
	SPECULAR_LIGHT += ATTENUATION * LIGHT_COLOR / PI * shine * metal * 0.39;
}
