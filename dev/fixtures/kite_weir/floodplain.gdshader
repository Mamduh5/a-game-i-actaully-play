shader_type spatial;
render_mode unshaded, cull_disabled;
#include "media.gdshaderinc"

uniform sampler2D loam : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_face : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ashlar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int surface_kind = 0;
varying vec3 world;
varying vec3 normal_at;
varying float eye_distance;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_at = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	eye_distance = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

float lightness(vec3 pigment) {
	return dot(pigment, vec3(0.28, 0.55, 0.17));
}

float wash(vec2 p) {
	return sin(p.x * 0.79 + p.y * 0.49) * sin(p.y * 0.69 - p.x * 0.37)
			+ sin(p.x * 2.98 - p.y * 2.07) * 0.18 + sin(p.x * 8.34 + p.y * 4.81) * 0.035;
}

float bank_clump(vec2 p, vec2 center, vec2 size, float tooth) {
	return 1.0 - smoothstep(0.43, 1.13, length((p - center) / size) + tooth * 0.27);
}

float path_mask(vec2 p, vec2 a, vec2 b, float width, float tooth) {
	vec2 axis = b - a;
	float t = clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0);
	float edge = length(p - mix(a, b, t)) + tooth * 0.34;
	return 1.0 - smoothstep(width * 0.38, width, edge);
}

vec3 stone(vec2 p, float graphite) {
	vec3 blend = pow(abs(normal_at), vec3(3.0));
	blend /= max(blend.x + blend.y + blend.z, 0.003);
	vec3 face_x = texture(slate_face, vec2(p.y * 0.245, world.y * 0.33 - p.y * 0.05)).rgb;
	vec3 face_y = texture(slate_face, vec2(p.x * 0.295 + p.y * 0.098, p.y * 0.255)).rgb;
	vec3 face_z = texture(slate_face, vec2(p.x * 0.28, world.y * 0.33 + p.x * 0.047)).rgb;
	vec3 face = face_x * blend.x + face_y * blend.y + face_z * blend.z;
	float band = world.y + p.x * 0.151 - p.y * 0.231;
	float cleavage = sin(band * 18.0 + sin(band * 5.2) * 2.03 + wash(p) * 0.72);
	float split = smoothstep(0.79, 0.98, cleavage) * (0.62 + wash(p) * 0.27);
	float light = day_treatment == 3 ? 0.45 : max(0.0, dot(normal_at, normalize(vec3(-0.60, 0.73, 0.31))));
	float tint = (lightness(face) - 0.35) * 0.86;
	vec3 slate = vec3(0.342, 0.363, 0.355) + tint + light * 0.18 - split * 0.109;
	return slate - graphite * 0.027;
}

void fragment() {
	vec2 p = world.xz;
	float broken = wash(p);
	float river = 10.8 + p.y * 0.22 + 2.25 * sin(p.y * 0.215 + 1.15);
	float half_width = 1.9 + 0.42 * sin(p.y * 0.29 - 0.15);
	float toe = abs(p.x - river) - half_width;
	float grit_note = smoothstep(0.84, 0.98, grit(floor(p * 64.0)));
	float fine_hatch = smoothstep(0.78, 0.99, sin(p.x * 29.0 + p.y * 41.0 + broken * 1.4));
	vec3 visible_ink = vec3(0.0);
	if (surface_kind == 0) {
		float dirt = lightness(texture(loam, p * 0.19).rgb) - 0.27;
		float thatch = lightness(texture(turf, p * 0.26 + vec2(0.17, 0.23)).rgb) - 0.32;
		float lawn = 0.30 + 0.29 * broken;
		lawn = max(lawn, bank_clump(p, vec2(-10.7, 5.2), vec2(6.3, 5.0), broken));
		lawn = max(lawn, bank_clump(p, vec2(5.6, 6.6), vec2(5.0, 5.8), broken));
		lawn = max(lawn, bank_clump(p, vec2(18.1, 4.0), vec2(5.3, 13.0), broken));
		lawn = max(lawn, bank_clump(p, vec2(-12.3, -10.3), vec2(10.4, 4.1), broken));
		lawn = max(lawn, (1.0 - smoothstep(0.32, 2.36, abs(toe - 1.14))) * 0.91);
		float apron = bank_clump(p, vec2(-2.6, -0.5), vec2(9.1, 7.4), broken);
		float walked = max(path_mask(p, vec2(-5.0, 10.5), vec2(-2.85, -5.75), 2.05, broken),
				path_mask(p, vec2(-3.6, -4.60), vec2(12.0, -4.0), 1.69, broken));
		walked = max(walked, path_mask(p, vec2(2.24, 4.7), vec2(10.87, 8.58), 1.85, broken));
		walked = max(walked, path_mask(p, vec2(16.3, -4.1), vec2(18.2, 8.7), 1.5, broken));
		float cover = smoothstep(0.22, 0.82, lawn * (1.0 - apron * 0.76) * (1.0 - walked * 0.82));
		float wash_pool = 1.0 - smoothstep(0.17, 0.82, abs(broken + sin(p.y * 0.46) * 0.31));
		float grain = lightness(texture(ashlar, p * 0.127).rgb) - 0.43;
		vec3 earth = vec3(0.514, 0.482, 0.426) + dirt * 0.40 + broken * 0.024;
		vec3 grass = vec3(0.405, 0.471, 0.335) + thatch * 0.43 + broken * 0.036;
		float daylight = day_treatment == 1 ? 1.0 - night : 0.0;
		grass += daylight * vec3(-0.042, 0.016, -0.021);
		vec3 dry_gray = vec3(0.666, 0.640, 0.570) + grain * 0.28 - fine_hatch * grit_note * 0.065;
		dry_gray = mix(dry_gray, vec3(0.728, 0.704, 0.637), wash_pool * 0.42);
		dry_gray += daylight * vec3(0.032, 0.046, 0.054);
		earth = mix(earth, dry_gray, max(walked * 0.84, apron * 0.55));
		visible_ink = mix(earth, grass, cover);
		float rise = smoothstep(0.53, 1.36, world.y) * (0.75 + 0.24 * broken);
		float steep = (1.0 - smoothstep(0.45, 0.90, normal_at.y)) * 0.91;
		visible_ink = mix(visible_ink, stone(p, grit_note), max(rise, steep) * (1.0 - cover * 0.53));
		float damp = 1.0 - smoothstep(-0.22, 0.93, toe + broken * 0.16);
		visible_ink = mix(visible_ink, vec3(0.29, 0.32, 0.294) + thatch * 0.28, damp * 0.76);
		float tooth = grit_note * smoothstep(0.43, 0.85, cover + damp + steep);
		float weather = smoothstep(0.35, 0.67, broken * sin(p.x * 0.66 + p.y * 1.91));
		visible_ink -= tooth * 0.054 + fine_hatch * weather * max(cover, 0.24) * 0.042;
	} else if (surface_kind == 1) {
		vec2 chipped = vec2(p.x + world.y * 0.61, p.y - world.y * 1.22);
		float brush = lightness(texture(ashlar, chipped * 0.42).rgb) - 0.43;
		float edge_chisel = smoothstep(0.86, 0.98, sin(chipped.x * 31.0 - chipped.y * 11.0));
		float join_stain = smoothstep(0.39, 0.81, sin(p.y * 4.05 + p.x * 2.24 + world.y * 1.25));
		float light = day_treatment == 3 ? 0.45 : max(0.0, dot(normal_at, normalize(vec3(-0.51, 0.85, 0.15))));
		float dark_edge = (1.0 - smoothstep(0.0, 0.50, COLOR.r));
		float daylight = day_treatment == 1 ? 1.0 - night : 0.0;
		float moss = smoothstep(0.24, 0.85, broken + COLOR.g * 0.55) * 0.24;
		vec3 grey = vec3(0.378, 0.388, 0.357) + light * 0.21 + brush * 0.57
				+ (COLOR.r - 0.55) * 0.24 - dark_edge * 0.083;
		grey += daylight * mix(vec3(-0.034, -0.032, -0.024), vec3(0.038, 0.043, 0.043), light);
		visible_ink = mix(grey, vec3(0.383, 0.448, 0.304), moss)
				- fine_hatch * grit_note * 0.085 - edge_chisel * join_stain * 0.041;
	} else {
		float ground_shadow = clamp(COLOR.r, 0.0, 1.0);
		float lichen = smoothstep(0.39, 0.82, broken + COLOR.g * 0.26) * 0.34;
		visible_ink = stone(p, grit_note) * (0.69 + ground_shadow * 0.35);
		visible_ink = mix(visible_ink, vec3(0.43, 0.46, 0.323), lichen * max(normal_at.y, 0.0));
		if (COLOR.b > 0.25) {
			visible_ink *= 0.51 + COLOR.r * 0.60;
		}
	}
	ALBEDO = page_light(visible_ink, world, eye_distance);
}
