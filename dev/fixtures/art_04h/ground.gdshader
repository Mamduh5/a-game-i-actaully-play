shader_type spatial;
render_mode unshaded, cull_disabled;

#include "media.gdshaderinc"

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D silt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool stonework = false;

varying vec3 world_position;
varying float view_depth;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	view_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

float margin(vec2 p, vec2 anchor, vec2 radii) {
	vec2 q = (p - anchor) / radii;
	float tooth = sin(p.x * 2.6 + p.y * 1.17) * sin(p.y * 0.54 - p.x * 0.74) * 0.10;
	return 1.0 - smoothstep(0.48, 1.06, length(q) + tooth);
}

float trail(vec2 p, vec2 start, vec2 finish, float width) {
	vec2 along = finish - start;
	float t = clamp(dot(p - start, along) / dot(along, along), 0.0, 1.0);
	float edge = length(p - (start + along * t)) + sin(p.x * 0.94 + p.y * 0.75) * 0.25;
	return 1.0 - smoothstep(width * 0.26, width, edge);
}

void fragment() {
	vec2 p = world_position.xz;
	float river = 10.8 + p.y * 0.22 + 2.25 * sin(p.y * 0.215 + 1.15);
	float half_width = 1.90 + 0.42 * sin(p.y * 0.29 - 0.15);
	float bank = abs(p.x - river) - half_width;
	vec3 page = texture(paper, p * 0.073).rgb;
	vec3 chalk = texture(slate, p * 0.097 + vec2(world_position.y * 0.13, 0.)).rgb;
	vec3 clay = texture(silt, p * 0.084 + vec2(0.04, 0.24)).rgb;
	float highland = smoothstep(0.24, 1.25, world_position.y);
	float shoulder = sin(p.x * 0.23 + p.y * 0.39);
	float pooled = 0.34 + 0.25 * shoulder + 0.12 * sin(p.x * 0.91 - p.y * 0.51);
	float dry_wash = smoothstep(0.02, 0.92, pooled + highland * 0.57);
	float clear_court = 1.0 - smoothstep(0.60, 1.17, length((p - vec2(-2.8, 3.2)) / vec2(10.7, 7.1)));
	vec3 pigment = mix(page * vec3(0.99, 0.99, 1.015), clay * vec3(0.93, 0.94, 0.94), dry_wash);
	pigment = mix(pigment, page, clear_court * 0.86);
	float old_road = max(trail(p, vec2(-3.6, 8.9), vec2(-3.16, -6.8), 1.97),
			trail(p, vec2(-3.13, -4.3), vec2(8.25, -4.08), 1.57));
	old_road = max(old_road, trail(p, vec2(0.37, 4.8), vec2(9.78, 8.54), 1.56));
	float sheets = max(margin(p, vec2(-11.4, 4.2), vec2(6.0, 6.7)),
			margin(p, vec2(-8.85, -7.7), vec2(5.5, 4.2)));
	sheets = max(sheets, margin(p, vec2(16.1, -7.3), vec2(4.9, 8.5)));
	sheets = max(sheets, margin(p, vec2(-9.2, 11.9), vec2(7.3, 3.9)));
	float slope = 1.0 - smoothstep(0.66, 0.984, world_normal.y);
	pigment = mix(pigment, chalk * vec3(0.79, 0.84, 0.93), max(highland * 0.63, sheets * 0.55));
	pigment = mix(pigment, clay * vec3(0.90, 0.86, 0.78), sheets * 0.33);
	pigment = mix(pigment, chalk * vec3(0.78, 0.80, 0.83), slope * 0.51);
	pigment = mix(pigment, mix(page, clay * vec3(0.91, 0.89, 0.88), 0.55), old_road * 0.40);
	float siltbank = 1.0 - smoothstep(0.24, 2.5, bank + 0.19 * sin(p.y * 1.92));
	float wetrim = 1.0 - smoothstep(-0.30, 0.64, bank + 0.09 * sin(p.y * 6.2));
	pigment = mix(pigment, clay * vec3(0.82, 0.85, 0.78), siltbank * 0.43);
	pigment = mix(pigment, vec3(0.398, 0.442, 0.424), wetrim * 0.83);
	float n = speck(floor((p + vec2(world_position.y)) * 40.0));
	float tooth = smoothstep(0.83, 0.98, n);
	float hatch = smoothstep(0.83, 0.97, sin(p.x * 41.0 + p.y * 16.0 + sin(p.y * 4.65)));
	float drag = smoothstep(0.39, 0.68, sin(p.x * 2.05 - p.y * 5.37) * sin(p.y * 2.3 + p.x * 3.01));
	pigment -= tooth * (siltbank * 0.10 + sheets * 0.068) + hatch * drag * max(slope, sheets * 0.80) * 0.11;
	if (stonework) {
		vec3 chips = texture(slate, vec2(p.x + p.y * 0.31, p.y + world_position.y * 2.0) * 0.21).rgb;
		float face = dot(normalize(world_normal), normalize(vec3(-0.43, 0.81, -0.37)));
		float ink = max(hatch * drag * 0.51, tooth * 0.38);
		pigment = mix(vec3(0.23, 0.237, 0.27), chips * vec3(0.90, 0.88, 0.87),
				clamp(0.39 + face * 0.59, 0.10, 0.92));
		pigment = mix(pigment, pigment * 0.71, ink);
	}
	ALBEDO = pigment_light(pigment, world_position, view_depth);
}
