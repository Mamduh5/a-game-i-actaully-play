shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "media.gdshaderinc"

// 0 is the soil and paper field, 1 is UV-aligned graphite wood, 2 is bedded stone.
uniform int surface = 0;
uniform bool painted = false;
uniform bool cutaway = false;
uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D component : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wash : filter_linear_mipmap, repeat_disable;
uniform sampler2D pencil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 wash_origin = vec2(-49.0, -75.0);
uniform vec2 wash_extent = vec2(102.0, 110.0);

uniform vec4 substrate : source_color = vec4(0.70, 0.64, 0.55, 1.0);
uniform vec4 graphite : source_color = vec4(0.28, 0.29, 0.285, 1.0);
uniform vec4 pigment : source_color = vec4(0.36, 0.40, 0.29, 1.0);
uniform float pencil_strength = 0.74;
uniform float direct_weight = 0.57;

varying vec3 metre;
varying vec3 point;
varying vec3 local_face;
varying vec3 world_face;
varying vec4 medium;
varying float shade;

void vertex() {
	point = VERTEX;
	local_face = NORMAL;
	world_face = MODEL_NORMAL_MATRIX * NORMAL;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	medium = COLOR;
	vec2 shift = surface == 0 ? vec2(0.0) : vec2(0.23, -0.19) * metre.y;
	shade = canopy_cover(metre.xz - shift);
}

vec3 slab_weights() {
	vec3 w = pow(abs(normalize(local_face)) + 0.011, vec3(4.8));
	return w / (w.x + w.y + w.z);
}

vec2 bedding() { return vec2(point.x + point.z * 0.17, point.z * 0.81) * 0.43; }
vec2 left_face() { return vec2(point.z, point.y - point.z * 0.19) * vec2(0.47, 0.62); }
vec2 front_face() { return vec2(point.x, point.y - point.x * 0.17) * vec2(0.49, 0.59); }

vec3 slate_plate(float bias) {
	vec3 w = slab_weights();
	return texture(dry, bedding(), bias).rgb * w.y
		+ texture(dry, left_face() + 0.21, bias).rgb * w.x
		+ texture(dry, front_face() + 0.39, bias).rgb * w.z;
}

vec2 wood_uv(vec2 branch_uv) {
	float chapter = floor(medium.r * 4.0);
	vec2 corner = vec2(mod(chapter, 2.0), floor(chapter * 0.5));
	return (corner + (vec2(fract(branch_uv.x), clamp(branch_uv.y, 0.0, 1.0)) * 0.968 + 0.016)) * 0.5;
}

// The C substrate keeps the ART-04F textures, coordinate scales and value composition.
vec3 original_floor(vec2 q, out float coverage, out float exposed) {
	vec2 strokes = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * q;
	vec3 leaf = texture(duff, strokes * 0.54 + vec2(0.27, 0.61)).rgb;
	vec3 lichen = texture(moss, q * 0.57 + vec2(0.33, 0.77)).rgb;
	vec3 shale = texture(slate, vec2(q.x + q.y * 0.29, q.y - q.x * 0.18) * 0.40).rgb;
	vec3 worn = texture(paper, strokes * 0.36 + vec2(0.56, 0.26)).rgb;
	coverage = shade;
	if (!reduced) {
		float lace = smoothstep(0.31, 0.76, lichen.g + (leaf.g - leaf.b) * 0.58);
		coverage = clamp(shade * (0.68 + 0.40 * lace), 0.0, 1.0);
	}
	float deposited = smoothstep(0.30, 0.81, medium.g + lichen.g * 0.18 + medium.a * 0.18);
	vec3 ink = mix(leaf * vec3(0.93, 0.98, 1.03), lichen * vec3(0.96, 1.05, 1.06), deposited);
	float veins = smoothstep(0.36, 0.62, shale.r + (shale.g - shale.b) * 0.5);
	float rock = smoothstep(0.30, 0.90, medium.b + veins * 0.25 - medium.a * 0.1);
	ink = mix(ink, shale * vec3(0.93, 0.98, 1.05), rock * 0.83);
	float grain = (leaf.r - leaf.g) * 0.75 + (worn.r - worn.b) * 0.22 - 0.105;
	float edge = 1.0 - smoothstep(0.036, 0.29, abs(medium.r - 0.56));
	float abrasion = !reduced ? (stipple(q * 29.0) - 0.5) * edge * 0.091 : 0.0;
	exposed = smoothstep(0.15, 0.92, medium.r + grain * 0.92 + abrasion - medium.a * 0.05);
	vec3 dry_paper = mix(worn * vec3(1.045, 1.075, 1.105), worn * vec3(0.93, 0.99, 1.08), coverage * 0.51);
	ink = mix(ink, dry_paper, exposed * (1.0 - rock * 0.53));
	float damp = smoothstep(0.31, 0.90, coverage * 0.59 + medium.b * 0.49);
	return ink * (1.0 - pow(medium.a, 0.74) * 0.44) * (1.0 - wet * damp * 0.24);
}

vec3 original_sculpt(vec2 fibre, vec2 branch_uv) {
	bool stone = surface == 2;
	vec3 exposed = stone ? slate_plate(0.0) : texture(dry, fibre).rgb;
	vec3 lichen = texture(moss, stone ? bedding() * 0.87 : fibre + 0.15).rgb;
	if (!stone && painted) {
		vec3 drawing = texture(component, wood_uv(branch_uv)).rgb;
		vec3 crushed = texture(dry, fibre, 2.8).rgb;
		vec3 fine = exposed - crushed;
		exposed = mix(exposed, drawing * (0.92 + crushed * 0.13), medium.a * 0.78) + fine * 0.63;
	}
	float damp = smoothstep(0.18, 0.76, medium.g + (lichen.g - lichen.r) * 0.61);
	vec3 ink = mix(exposed, lichen, damp * (stone ? 0.66 : 0.47));
	return ink * vec3(0.98, 1.0, 1.04) * (1.0 - medium.b * (stone ? 0.47 : 0.36)) * (1.0 - wet * (0.04 + damp * 0.12));
}

vec3 painted_floor(vec2 q, out float coverage, out float exposed) {
	vec3 wash_strokes = texture(wash, (q - wash_origin) / wash_extent).rgb;
	vec2 stroke = vec2(q.x + q.y * 0.32, q.y - q.x * 0.32);
	float paper_marks = value_of(texture(paper, stroke * 0.34, 0.63).rgb);
	vec3 leaves = texture(duff, q * 0.46, 1.10).rgb;
	vec3 moss_grain = texture(moss, stroke * 0.51, 0.95).rgb;
	float bed_marks = value_of(texture(slate, q * 0.39, 0.80).rgb);
	float abrasion = (paper_marks - 0.49) * 0.25;
	exposed = smoothstep(0.11, 0.94, medium.r + abrasion - medium.a * 0.12);
	float bed = smoothstep(0.20, 0.77, medium.b);
	float glaze = smoothstep(0.24, 0.83, medium.g * 0.58 + wash_strokes.b * 0.76 + (moss_grain.g - 0.40) * 0.46);
	vec3 earth = mix(graphite.rgb, pigment.rgb, glaze * (1.0 - bed * 0.68));
	vec3 deposition = mix(leaves, moss_grain, glaze);
	earth = mix(earth * (0.73 + 0.63 * value_of(deposition)), deposition * 0.83, 0.26);
	earth = mix(earth, mix(graphite.rgb, substrate.rgb, 0.24 + 0.32 * bed_marks), bed * 0.57);
	vec3 worn = substrate.rgb * (0.91 + (paper_marks - 0.50) * 0.52 + wash_strokes.r * 0.18);
	worn = mix(worn, worn * vec3(0.80, 0.89, 0.99), wash_strokes.g * 0.68);
	coverage = clamp(shade * 0.51 + wash_strokes.g * 0.61 - wash_strokes.r * 0.17, 0.0, 1.0);
	float roots = 1.0 - pow(medium.a, 0.85) * mix(0.34, 0.43, exposed);
	vec3 ink = mix(earth, worn, exposed * (1.0 - bed * 0.22));
	return ink * roots * (1.0 - wet * (0.07 + coverage * 0.16));
}

vec3 painted_sculpt(vec2 fibre, vec2 branch_uv) {
	bool stone = surface == 2;
	vec3 face = normalize(world_face);
	// The narrow exposed faces carry pale drawing values even in fill light.
	float rise = smoothstep(-0.20, 0.82, face.y);
	float flank = smoothstep(-0.63, 0.86, dot(face, vec3(-0.68, 0.35, 0.64)));
	float tooth = value_of(stone ? slate_plate(0.62) : texture(dry, fibre, 0.75).rgb);
	float plate = tooth;
	if (!stone && painted) {
		// Measure the footprint before wrapping so the seam cannot request an unrelated mip.
		vec3 overpaint = textureGrad(component, wood_uv(branch_uv), dFdx(branch_uv) * 0.92, dFdy(branch_uv) * 0.92).rgb;
		plate = mix(tooth, value_of(overpaint), medium.a * 0.82);
	}
	float cut = smoothstep(0.25, 0.64, plate);
	float value = cut * 0.50 + rise * 0.22 + flank * 0.22;
	vec3 ink = mix(graphite.rgb, substrate.rgb, value);
	float stain = smoothstep(0.24, 0.70, medium.g * (0.68 + rise * 0.46));
	ink = mix(ink, pigment.rgb * (0.71 + rise * 0.35 + cut * 0.30), stain * (stone ? 0.55 : 0.47));
	float joint = medium.b * (1.0 - rise * 0.65);
	return ink * (0.69 + tooth * 0.64) * (1.0 - joint * 0.38) * (1.0 - wet * (0.07 + stain * 0.12));
}

vec2 pressure(vec2 uv) {
	// The persistent layer and its crosshatch share registration and mip filtering.
	return texture(pencil, uv).rg;
}

vec2 surface_pressure(vec2 fibre) {
	if (surface == 0) {
		vec2 q = metre.xz;
		return pressure(vec2(q.x + q.y * 0.48, q.y - q.x * 0.48) * 0.53);
	}
	if (surface == 1) {
		return pressure(fibre * vec2(0.83, 0.67));
	}
	vec3 w = slab_weights();
	return pressure(bedding().yx * vec2(1.14, 0.84)) * w.y
		+ pressure(left_face().yx * vec2(1.10, 0.80) + 0.27) * w.x
		+ pressure(front_face().yx * vec2(1.10, 0.84) + 0.61) * w.z;
}

void fragment() {
	if (cutaway && stipple(FRAGCOORD.xy) < reveal(metre, 0.986, 0.72, 1.45, vec3(1.0, 0.78, 0.80))) {
		discard;
	}
	bool floor = surface == 0;
	float depth = drawn() ? wash_depth(metre) : vault_air(metre, viewpoint);
	float coverage = clamp(shade - metre.y * 0.016, 0.0, 1.0);
	float exposed = 0.0;
	vec3 ink;
	if (floor) {
		ink = drawn() ? painted_floor(metre.xz, coverage, exposed) : original_floor(metre.xz, coverage, exposed);
	} else {
		ink = drawn() ? painted_sculpt(UV, UV2) : original_sculpt(UV, UV2);
	}
	if (hatched() && inspection == 0) {
		float face = dot(normalize(world_face), sun_axis);
		float load = 1.0 - smoothstep(-0.18, 0.87, face - coverage * 0.40);
		vec2 stroke = surface_pressure(UV);
		float primary = stroke.r * smoothstep(0.13, 0.64, load);
		float cross = stroke.g * smoothstep(0.53, 0.99, load) * 0.72;
		float strength = pencil_strength * (study == 3 ? 0.67 : 1.0) * (1.0 - depth * 0.91);
		strength *= floor ? (1.0 - exposed * 0.86) : 1.0;
		ink *= mix(vec3(1.0), vec3(0.43, 0.50, 0.57), (primary + cross * (1.0 - primary)) * strength);
	}
	if (drawn()) {
		ALBEDO = ink * direct_weight * (1.0 - depth * 0.91);
		EMISSION = painted_fill(ink, coverage, depth, floor ? 1.04 : 1.0);
	} else if (floor) {
		ALBEDO = ink * (1.0 - 0.69 * depth) * (0.98 - coverage * 0.38);
		vec3 tint = mix(vec3(1.0, 0.98, 0.94), vec3(0.73, 0.88, 1.05), coverage * 0.72);
		EMISSION = ink * fill * tint * (0.78 - coverage * 0.22) * (1.0 - depth * 0.52);
		EMISSION += air * depth * (0.24 + fill * 0.16);
	} else {
		ALBEDO = ink * (1.0 - depth * 0.74) * (1.0 - coverage * 0.18);
		vec3 tint = mix(vec3(1.02, 0.98, 0.94), vec3(0.84, 0.92, 1.06), coverage);
		EMISSION = ink * fill * (0.91 - depth * 0.58 - coverage * 0.13) * tint;
		EMISSION += air * depth * (0.25 + fill * 0.20);
	}
	if (inspection == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = ink;
	} else if (inspection == 2) {
		ALBEDO = vec3(0.72);
		EMISSION = fill * 0.27;
	} else if (inspection == 3) {
		ALBEDO = vec3(0.0);
		vec3 floor_mask = vec3(medium.r, max(medium.g, medium.a * 0.65), medium.b);
		EMISSION = floor ? floor_mask : (surface == 1 ? vec3(0.70, medium.g * 0.47, medium.b * 0.45) : vec3(0.18, 0.38, 0.82));
	} else if (inspection == 4) {
		ALBEDO = vec3(0.0);
		EMISSION = normalize(world_face) * 0.5 + 0.5;
	}
}

void light() {
	float incidence = max(dot(NORMAL, LIGHT), 0.0);
	float original = surface == 0 ? incidence * 1.25 : (0.06 + 0.94 * incidence) * 1.47;
	float ramp = mix(incidence, smoothstep(0.03, 0.88, incidence), 0.42);
	float shaped = (0.09 + ramp * 0.91) * (surface == 0 ? 1.25 : 1.37);
	DIFFUSE_LIGHT += (hatched() && inspection == 0 ? shaped : original) * ATTENUATION * LIGHT_COLOR / PI;
}
