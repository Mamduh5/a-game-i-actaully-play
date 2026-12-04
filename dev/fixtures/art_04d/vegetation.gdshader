shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled, depth_prepass_alpha;

uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 fill = vec3(0.70, 0.70, 0.67);
uniform vec3 air : source_color = vec3(0.60, 0.63, 0.59);
uniform float clock = 0.0;
uniform float breeze = 0.04;
uniform float weather = 0.0;
uniform float thin_canopy = 0.0;
uniform vec3 traveler = vec3(0.0);

varying vec3 metre;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float wind = sin(clock * 1.45 + (base.x + base.z) * 0.36);
	float blade = pow(max(1.0 - UV.y, 0.0), 3.2);
	VERTEX.x += blade * breeze * (0.29 + weather * 0.71)
		* (wind + 0.27 * sin(UV.x * 4.1 + clock * 3.73 + base.z));
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 art = texture(pigment, UV);
	float layer = 0.85 * smoothstep(28.0, 64.0, distance(metre, CAMERA_POSITION_WORLD));
	if (thin_canopy > 0.0 && distance(metre, CAMERA_POSITION_WORLD) < distance(traveler, CAMERA_POSITION_WORLD)) {
		vec3 point = (VIEW_MATRIX * vec4(metre, 1.0)).xyz;
		vec3 target = (VIEW_MATRIX * vec4(traveler, 1.0)).xyz;
		vec2 projected = point.xy / max(0.4, -point.z) - target.xy / max(0.4, -target.z);
		float reveal = (1.0 - smoothstep(0.033, 0.062, length(projected))) * thin_canopy;
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (grain < reveal) {
			discard;
		}
	}
	ALBEDO = mix(art.rgb * 0.90, air, layer);
	EMISSION = ALBEDO * mix(fill, max(fill, vec3(0.50)), layer);
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.34;
}

void light() {
	float incidence = max(0.22, abs(dot(NORMAL, LIGHT)));
	DIFFUSE_LIGHT += incidence * ATTENUATION * LIGHT_COLOR / PI;
}
