shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_prepass_alpha, specular_disabled;

#include "media.gdshaderinc"

uniform sampler2D drawing : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 leaf_tone : source_color = vec4(0.62, 0.74, 0.58, 1.0);
uniform float clock = 0.0;
uniform float amplitude = 0.14;
uniform bool canopy = false;
uniform bool litter = false;

varying vec3 metre;
varying vec3 world_face;
varying float shade;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float wind = sin(clock * 1.45 + base.x * 0.36 - base.z * 0.29);
	float tips = pow(canopy ? UV.y : 1.0 - UV.y, 1.95);
	VERTEX.x += amplitude * tips * (0.40 + wet * 0.49) * (wind + sin(clock * 2.6 + UV.x * 4.1) * 0.24);
	VERTEX.z += amplitude * tips * (0.25 + wet * 0.19) * wind;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_face = MODEL_NORMAL_MATRIX * NORMAL;
	shade = canopy_cover(metre.xz) * (canopy ? 0.47 : 0.82);
}

void fragment() {
	vec4 plate = texture(drawing, UV);
	if (!litter && plate.a > 0.32 && stipple(FRAGCOORD.xy) < reveal(metre, 0.983, 0.68, 1.35, vec3(1.0))) {
		discard;
	}
	vec3 ink = plate.rgb * (litter ? vec3(0.82, 0.84, 0.85) : vec3(0.96, 1.0, 1.01));
	float depth = drawn() ? wash_depth(metre) : vault_air(metre, viewpoint);
	if (drawn()) {
		float value = value_of(ink);
		vec3 quiet = value * leaf_tone.rgb * 1.41;
		float edge = smoothstep(0.36, 0.82, plate.a) * smoothstep(0.36, 0.69, value);
		// The alpha edge and paper coloured tips belong to the original drawing.
		ink = mix(ink, litter ? vec3(value) : quiet, litter ? 0.16 : 0.35);
		ink *= 0.93 + edge * 0.16 - wet * 0.10;
		ALBEDO = ink * (0.72 - depth * 0.53);
		EMISSION = painted_fill(ink, shade, depth, 0.96);
	} else {
		ALBEDO = ink * (1.0 - 0.72 * depth) * (1.0 - shade * 0.21);
		EMISSION = ink * fill * (0.86 - 0.47 * depth) * mix(vec3(1.0, 0.98, 0.96), vec3(0.76, 0.93, 1.02), shade);
		EMISSION += air * depth * (0.22 + fill * 0.19);
	}
	if (inspection == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = ink;
	} else if (inspection == 2) {
		ALBEDO = vec3(0.72);
		EMISSION = fill * 0.27;
	} else if (inspection == 3) {
		ALBEDO = vec3(0.0);
		EMISSION = litter ? vec3(0.75, 0.33, 0.13) : vec3(0.24, 0.69, 0.43);
	} else if (inspection == 4) {
		ALBEDO = vec3(0.0);
		EMISSION = normalize(world_face) * 0.5 + 0.5;
	}
	ALPHA = plate.a;
	ALPHA_SCISSOR_THRESHOLD = litter ? 0.28 : 0.32;
}

void light() {
	float incidence = abs(dot(NORMAL, LIGHT));
	if (hatched() && inspection == 0) {
		incidence = mix(incidence, smoothstep(0.14, 0.94, incidence), 0.34);
	}
	DIFFUSE_LIGHT += (0.25 + incidence * 0.75) * ATTENUATION * LIGHT_COLOR / PI * 1.06;
}
