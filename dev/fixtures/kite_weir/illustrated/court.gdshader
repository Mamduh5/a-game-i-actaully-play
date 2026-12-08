shader_type spatial;
render_mode unshaded, cull_disabled;
#include "../media.gdshaderinc"

uniform sampler2D limestone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int surface_kind = 0;
varying vec3 world;
varying vec3 stone_normal;
varying float eye_depth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	eye_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

vec2 mirror_tile(vec2 p) {
	return 1.0 - abs(fract(p * 0.5) * 2.0 - 1.0);
}

float pool(vec2 p, vec2 center, vec2 scale, float breakup) {
	return 1.0 - smoothstep(0.57, 1.13, length((p - center) / scale) + breakup);
}

void fragment() {
	vec2 p = world.xz;
	float river = 10.8 + p.y * 0.22 + 2.25 * sin(p.y * 0.215 + 1.15);
	float bank = abs(p.x - river) - (1.9 + 0.42 * sin(p.y * 0.29 - 0.15));
	float wash = sin(p.x * 0.66 + p.y * 0.49) * sin(p.y * 0.69 - p.x * 0.37);
	float dry = smoothstep(-0.38, 0.62, wash + cos(p.x * 0.28 - p.y * 0.17) * 0.32);
	float slope = max(stone_normal.y, 0.0);
	float sun = max(dot(stone_normal, normalize(vec3(-0.48, 0.77, 0.40))), 0.0);
	vec2 pigment_uv = p * 0.133 + vec2(world.y * 0.36, -world.y * 0.26);
	vec3 pigment = texture(limestone, mirror_tile(pigment_uv)).rgb;
	float fleck = dot(pigment, vec3(0.26, 0.61, 0.13));
	vec3 wet_ink = vec3(0.085, 0.29, 0.28);
	vec3 slate = mix(vec3(0.125, 0.215, 0.27), vec3(0.48, 0.57, 0.56), sun);
	slate += (fleck - 0.43) * 0.36;
	vec3 base;
	if (surface_kind == 0) {
		float court = pool(p, vec2(-1.02, -1.35), vec2(6.88, 6.0), wash * 0.12);
		float approach = pool(p, vec2(-3.5, 5.75), vec2(2.7, 5.0), wash * 0.16);
		float apron = max(court, approach);
		vec3 meadow = mix(vec3(0.20, 0.37, 0.31), vec3(0.46, 0.48, 0.28), dry);
		meadow += (fleck - 0.41) * mix(0.76, 0.46, dry);
		vec3 stone_floor = pigment * vec3(0.93, 0.96, 0.88) + vec3(0.075, 0.047, 0.028);
		float shade = max(pool(p, vec2(-6.3, -5.7), vec2(3.03, 0.93), wash * 0.13),
				pool(p, vec2(0.65, -5.5), vec2(2.53, 0.89), wash * 0.13));
		stone_floor = mix(stone_floor, stone_floor * vec3(0.67, 0.75, 0.80), shade * 0.66);
		base = mix(meadow, stone_floor, apron * 0.96);
		base = mix(base, slate, max(smoothstep(0.63, 1.41, world.y) * 0.89, 1.0 - smoothstep(0.43, 0.86, slope)));
		base = mix(base, wet_ink + (fleck - 0.4) * 0.42, 1.0 - smoothstep(-0.26, 1.0, bank + wash * 0.18));
	} else {
		float lime = smoothstep(0.41, 0.72, COLOR.r) * slope;
		base = mix(slate * (0.79 + COLOR.r * 0.27), vec3(0.64, 0.68, 0.56) + (pigment - 0.45) * 0.39, lime);
		base = mix(base, vec3(0.24, 0.39, 0.28), smoothstep(0.31, 0.95, wash) * 0.30 * slope);
	}
	ALBEDO = page_light(base, world, eye_depth);
}
