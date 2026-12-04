shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_prepass_alpha, specular_disabled;

uniform sampler2D drawing : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fill = vec3(0.71, 0.72, 0.69);
uniform vec3 air : source_color = vec3(0.58, 0.64, 0.67);
uniform vec3 traveler;
uniform float clock = 0.0;
uniform float weather = 0.0;
uniform float amplitude = 0.15;
uniform bool canopy = false;
uniform bool litter = false;

varying vec3 metre;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float anchored = canopy ? clamp(UV.y, 0.0, 1.0) : (1.0 - UV.y);
	float wind = sin(clock * 1.79 + base.x * 0.46 - base.z * 0.22);
	float tips = pow(max(0.0, anchored), 1.7);
	VERTEX.x += amplitude * tips * (0.63 + weather * 0.37) * (wind + sin(clock * 2.9 + UV.x * 3.8) * 0.23);
	VERTEX.z += amplitude * tips * (0.25 + weather * 0.23) * wind;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 plate = texture(drawing, UV);
	if (canopy && distance(metre, CAMERA_POSITION_WORLD) < distance(traveler, CAMERA_POSITION_WORLD)) {
		vec3 a = (VIEW_MATRIX * vec4(metre, 1.0)).xyz;
		vec3 b = (VIEW_MATRIX * vec4(traveler, 1.0)).xyz;
		float away = length(a.xy / max(0.2, -a.z) - b.xy / max(0.2, -b.z));
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (grain < 1.0 - smoothstep(0.038, 0.076, away)) {
			discard;
		}
	}
	float falloff = smoothstep(28.0, 57.0, distance(metre, CAMERA_POSITION_WORLD)) * 0.86;
	vec3 ink = plate.rgb * (litter ? vec3(0.87, 0.84, 0.80) : vec3(0.94, 0.98, 0.94));
	ALBEDO = ink * (1.0 - 0.67 * falloff);
	EMISSION = ink * fill * (0.88 - falloff * 0.47) + air * falloff * (0.20 + fill * 0.16);
	ALPHA = plate.a;
	ALPHA_SCISSOR_THRESHOLD = litter ? 0.28 : 0.34;
}

void light() {
	float incidence = abs(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += (0.33 + incidence * 0.67) * ATTENUATION * LIGHT_COLOR / PI;
}
