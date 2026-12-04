shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "canopy.gdshaderinc"

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fill = vec3(0.71, 0.72, 0.70);
uniform vec3 air : source_color = vec3(0.44, 0.51, 0.56);
uniform float wet = 0.0;

varying vec3 metre;
varying vec4 medium;
varying float foliage_shadow;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	medium = COLOR;
	foliage_shadow = canopy_cover(metre.xz);
}

void fragment() {
	vec2 q = metre.xz;
	vec2 strokes = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * q;
	vec3 leaf = texture(duff, strokes * 0.54 + vec2(0.27, 0.61)).rgb;
	vec3 lichen = texture(moss, q * 0.57 + vec2(0.33, 0.77)).rgb;
	vec3 shale = texture(slate, vec2(q.x + q.y * 0.29, q.y - q.x * 0.18) * 0.40).rgb;
	vec3 worn = texture(paper, strokes * 0.36 + vec2(0.56, 0.26)).rgb;
	float contact = 1.0 - pow(medium.a, 0.74) * 0.44;
	float dapple = foliage_shadow;
	if (!reduced) {
		float lace = smoothstep(0.31, 0.76, lichen.g + (leaf.g - leaf.b) * 0.58);
		dapple = clamp(foliage_shadow * (0.68 + 0.40 * lace), 0.0, 1.0);
	}
	float deposited = smoothstep(0.30, 0.81, medium.g + lichen.g * 0.18 + medium.a * 0.18);
	vec3 ink = mix(leaf * vec3(0.93, 0.98, 1.03), lichen * vec3(0.96, 1.05, 1.06), deposited);
	float veins = smoothstep(0.36, 0.62, shale.r + (shale.g - shale.b) * 0.5);
	float rock = smoothstep(0.30, 0.90, medium.b + veins * 0.25 - medium.a * 0.1);
	ink = mix(ink, shale * vec3(0.93, 0.98, 1.05), rock * 0.83);
	float grain = (leaf.r - leaf.g) * 0.75 + (worn.r - worn.b) * 0.22 - 0.105;
	float edge = 1.0 - smoothstep(0.036, 0.29, abs(medium.r - 0.56));
	float abrasion = !reduced ? (stipple(q * 29.0) - 0.5) * edge * 0.091 : 0.0;
	float exposed = smoothstep(0.15, 0.92, medium.r + grain * 0.92 + abrasion - medium.a * 0.05);
	vec3 dry_paper = mix(worn * vec3(1.045, 1.075, 1.105), worn * vec3(0.93, 0.99, 1.08), dapple * 0.51);
	ink = mix(ink, dry_paper, exposed * (1.0 - rock * 0.53));
	float damp = smoothstep(0.31, 0.90, dapple * 0.59 + medium.b * 0.49);
	ink *= contact * (1.0 - max(0.0, wet) * damp * 0.24);
	float distance_ink = vault_air(metre, CAMERA_POSITION_WORLD);
	ALBEDO = ink * (1.0 - 0.69 * distance_ink) * (0.98 - dapple * 0.38);
	vec3 shade = mix(vec3(1.0, 0.98, 0.94), vec3(0.73, 0.88, 1.05), dapple * 0.72);
	EMISSION = ink * fill * shade * (0.78 - dapple * 0.22) * (1.0 - distance_ink * 0.52);
	EMISSION += air * distance_ink * (0.24 + fill * 0.16);
}

void light() {
	float incident = max(0.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += incident * ATTENUATION * LIGHT_COLOR / PI * 1.25;
}
