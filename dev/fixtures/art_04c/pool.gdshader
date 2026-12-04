shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D wash : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seconds = 0.0;
uniform vec2 impact = vec2(-10.8, -8.35);
uniform float headwater = 0.0;

varying vec3 metre;
varying float water_depth;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	water_depth = COLOR.r * 4.0;
}

void fragment() {
	vec2 at = metre.xz;
	float t = seconds;
	vec2 bearing = vec2(-0.08, 0.21 + smoothstep(3.0, 13.0, at.y) * 0.32 + headwater * 0.27);
	vec3 pigment = texture(wash, (at - bearing * t) * 0.147).rgb;
	vec3 granules = texture(wash, at * 0.55 + bearing * t * 0.15 + 0.12).rgb;
	float depth = smoothstep(0.0, 2.8, water_depth);
	vec3 near_color = mix(vec3(0.37, 0.57, 0.53), pigment, 0.33);
	vec3 deep = mix(vec3(0.065, 0.26, 0.31), pigment, 0.48);
	vec3 pool = mix(near_color, deep, depth) + (granules - vec3(0.22, 0.50, 0.52)) * 0.095;

	vec2 impact_to = (at - impact) * vec2(0.90, 1.27);
	float spread = length(impact_to);
	float angle = atan(impact_to.y, impact_to.x);
	float wave = spread * 4.9 - t * 4.0 + granules.g * 5.1 + sin(angle * 3.0) * 0.85 + sin(angle * 7.0) * 0.45;
	float crests = pow(max(sin(wave), 0.0), 10.0);
	float broken = smoothstep(0.34, 0.51, pigment.g + granules.g * 0.27);
	float rings = crests * broken * smoothstep(0.65, 1.6, spread) *
		(1.0 - smoothstep(2.25, 6.2, spread)) * (1.0 - headwater);
	float current = pow(max(sin(at.x * 4.3 + at.y * 1.32 + sin(at.y * 0.91) + t * 1.14), 0.0), 16.0);
	current *= smoothstep(0.41, 0.55, pigment.g) * smoothstep(8.0, 20.0, at.y);
	float edge = smoothstep(0.018, 0.13, water_depth) * (1.0 - smoothstep(0.13, 0.26, water_depth));
	float skin = pow(max(sin(at.y * 6.6 + sin(at.x * 2.3 - t * 1.2) + at.x * 1.65 + t * 0.79), 0.0), 18.0);
	skin *= smoothstep(0.40, 0.58, pigment.g + granules.r * 0.19);
	ALBEDO = mix(pool, vec3(0.88, 0.87, 0.74),
		min(0.60, rings * 0.48 + current * 0.23 + edge * broken * 0.28 + skin * 0.17));
	ALPHA = smoothstep(0.01, 0.10, water_depth) * (0.41 + depth * 0.42 + rings * 0.13);
	if (headwater > 0.5) {
		float centre = -10.8 + sin((at.y + 11.0) * 0.25) * 0.44;
		ALPHA *= 1.0 - smoothstep(1.27, 1.93 + 0.17 * sin(at.y), abs(at.x - centre));
	}
}
