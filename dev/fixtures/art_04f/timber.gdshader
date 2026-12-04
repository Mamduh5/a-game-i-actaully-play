shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "canopy.gdshaderinc"

uniform sampler2D dry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D component : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fill = vec3(0.71, 0.72, 0.70);
uniform vec3 air : source_color = vec3(0.44, 0.51, 0.56);
uniform vec3 traveler;
uniform vec3 viewpoint;
uniform float wet = 0.0;
uniform bool stone = false;
uniform bool painted = true;
uniform bool cutaway = false;

varying vec3 metre;
varying vec3 local_point;
varying vec3 surface_face;
varying vec4 pigments;
varying float foliage_shadow;

void vertex() {
	local_point = VERTEX;
	surface_face = NORMAL;
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pigments = COLOR;
	foliage_shadow = canopy_cover(metre.xz - vec2(0.23, -0.19) * metre.y);
}

void fragment() {
	if (cutaway) {
		vec3 eye = traveler - viewpoint;
		vec3 hit = metre - viewpoint;
		float t = dot(hit, eye) / max(1.0, dot(eye, eye));
		vec3 delta = hit - eye * t;
		float radius = length(vec3(delta.x, delta.y * 0.78, delta.z * 0.80)) / max(t, 0.18);
		if (t > 0.0 && t < 0.986 && stipple(FRAGCOORD.xy) < 1.0 - smoothstep(0.72, 1.45, radius)) {
			discard;
		}
	}
	vec2 fibre = UV;
	vec3 exposed = texture(dry, fibre).rgb;
	vec3 lichen = texture(moss, fibre + 0.15).rgb;
	if (stone) {
		vec3 w = pow(abs(normalize(surface_face)) + 0.011, vec3(4.8));
		w /= w.x + w.y + w.z;
		vec2 bed = vec2(local_point.x + local_point.z * 0.17, local_point.z * 0.81) * 0.43;
		vec2 side = vec2(local_point.z, local_point.y - local_point.z * 0.19) * vec2(0.47, 0.62);
		vec2 front = vec2(local_point.x, local_point.y - local_point.x * 0.17) * vec2(0.49, 0.59);
		exposed = texture(dry, bed).rgb * w.y + texture(dry, side + 0.21).rgb * w.x
			+ texture(dry, front + 0.39).rgb * w.z;
		lichen = texture(moss, bed * 0.87).rgb;
	} else if (painted) {
		float chapter = floor(pigments.r * 4.0);
		vec2 corner = vec2(mod(chapter, 2.0), floor(chapter * 0.5));
		vec2 plate = (corner + (vec2(fract(UV2.x), clamp(UV2.y, 0.0, 1.0)) * 0.968 + 0.016)) * 0.5;
		vec3 drawing = texture(component, plate).rgb;
		vec3 crushed = texture(dry, fibre, 2.8).rgb;
		vec3 graphite = exposed - crushed;
		// Maintain the scale of the fine tooth over the different branch lengths.
		exposed = mix(exposed, drawing * (0.92 + crushed * 0.13), pigments.a * 0.78);
		exposed += graphite * 0.63;
	}
	float damp = smoothstep(0.18, 0.76, pigments.g + (lichen.g - lichen.r) * 0.61);
	float contact = 1.0 - pigments.b * (stone ? 0.47 : 0.36);
	vec3 ink = mix(exposed, lichen, damp * (stone ? 0.66 : 0.47));
	ink *= vec3(0.98, 1.0, 1.04) * contact * (1.0 - wet * (0.04 + damp * 0.12));
	float shadow = clamp(foliage_shadow - metre.y * 0.016, 0.0, 1.0);
	float softness = vault_air(metre, CAMERA_POSITION_WORLD);
	ALBEDO = ink * (1.0 - softness * 0.74) * (1.0 - shadow * 0.18);
	EMISSION = ink * fill * (0.91 - softness * 0.58 - shadow * 0.13) * mix(vec3(1.02, 0.98, 0.94), vec3(0.84, 0.92, 1.06), shadow);
	EMISSION += air * softness * (0.25 + fill * 0.20);
}

void light() {
	float hit = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += (0.06 + 0.94 * hit) * ATTENUATION * LIGHT_COLOR / PI * 1.47;
}
