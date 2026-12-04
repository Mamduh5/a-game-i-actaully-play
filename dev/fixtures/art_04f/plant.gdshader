shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_prepass_alpha, specular_disabled;

#include "canopy.gdshaderinc"

uniform sampler2D drawing : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fill = vec3(0.71, 0.72, 0.70);
uniform vec3 air : source_color = vec3(0.44, 0.51, 0.56);
uniform vec3 traveler;
uniform vec3 viewpoint;
uniform float clock = 0.0;
uniform float weather = 0.0;
uniform float amplitude = 0.14;
uniform bool canopy = false;
uniform bool litter = false;

varying vec3 metre;
varying float shade;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float wind = sin(clock * 1.45 + base.x * 0.36 - base.z * 0.29);
	float tips = pow(canopy ? UV.y : 1.0 - UV.y, 1.95);
	VERTEX.x += amplitude * tips * (0.40 + weather * 0.49) * (wind + sin(clock * 2.6 + UV.x * 4.1) * 0.24);
	VERTEX.z += amplitude * tips * (0.25 + weather * 0.19) * wind;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade = canopy_cover(metre.xz) * (canopy ? 0.47 : 0.82);
}

void fragment() {
	vec4 plate = texture(drawing, UV);
	if (!litter && plate.a > 0.32) {
		vec3 eye = traveler - viewpoint;
		vec3 hit = metre - viewpoint;
		float t = dot(hit, eye) / max(1.0, dot(eye, eye));
		float radius = length(hit - eye * t) / max(t, 0.24);
		if (t > 0.0 && t < 0.983 && stipple(FRAGCOORD.xy) < 1.0 - smoothstep(0.68, 1.35, radius)) {
			discard;
		}
	}
	float softness = vault_air(metre, CAMERA_POSITION_WORLD);
	vec3 earth = litter ? vec3(0.82, 0.84, 0.85) : vec3(0.96, 1.0, 1.01);
	vec3 ink = plate.rgb * earth;
	ALBEDO = ink * (1.0 - 0.72 * softness) * (1.0 - shade * 0.21);
	EMISSION = ink * fill * (0.86 - 0.47 * softness) * mix(vec3(1.0, 0.98, 0.96), vec3(0.76, 0.93, 1.02), shade);
	EMISSION += air * softness * (0.22 + fill * 0.19);
	ALPHA = plate.a;
	ALPHA_SCISSOR_THRESHOLD = litter ? 0.28 : 0.32;
}

void light() {
	float incidence = abs(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += (0.25 + incidence * 0.75) * ATTENUATION * LIGHT_COLOR / PI * 1.06;
}
