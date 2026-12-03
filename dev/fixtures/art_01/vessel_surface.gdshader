shader_type canvas_item;
render_mode unshaded;

uniform vec4 atlas_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float motion_clock = 0.0;
uniform float walking = 0.0;
uniform float shell_finish = 0.0;
uniform float half_shell = 0.0;
uniform float released = 0.0;
uniform float emergence = 1.16;
uniform float opacity = 1.0;

void fragment() {
	vec2 p = (UV - atlas_region.xy) / atlas_region.zw;
	// The feet and hands keep their registration. The long hair and cloth lag in different phases.
	float hair = smoothstep(0.15, 0.24, p.y) * (1.0 - smoothstep(0.42, 0.51, p.y));
	hair *= 1.0 - smoothstep(0.35, 0.52, p.x);
	float tail = smoothstep(0.50, 0.66, p.y) * (1.0 - smoothstep(0.73, 0.80, p.y));
	tail *= 1.0 - smoothstep(0.43, 0.53, p.x);
	float wind = mix(0.004, 0.009, walking);
	vec2 drift = vec2(wind * (hair * sin(motion_clock * 4.0) + tail * sin(motion_clock * 4.0 - 1.5)), 0.0);
	float seam = 0.50 + 0.037 * sin(p.y * 18.0 - 1.0);
	float separation = p.x - seam;
	drift.x += half_shell * released * 0.21 * (0.43 - p.y) * (0.43 - p.y);
	vec2 sample_at = atlas_region.xy + (p - drift) * atlas_region.zw;
	vec4 painted = texture(TEXTURE, sample_at);

	if (shell_finish > 0.0) {
		float value = dot(painted.rgb, vec3(0.30, 0.59, 0.11));
		vec3 nacre = mix(vec3(0.24, 0.30, 0.28), vec3(0.96, 0.92, 0.82), value);
		float edge = max(0.0, painted.a - texture(TEXTURE, sample_at + atlas_region.zw * vec2(-0.012, -0.006)).a);
		float glaze = 0.026 * sin((p.y + p.x * 0.45) * 31.0 + motion_clock * 2.9);
		painted.rgb = mix(painted.rgb, nacre + glaze + edge * 0.21, shell_finish);
		painted.a *= 1.0 - smoothstep(emergence - 0.14, emergence + 0.055, p.y);
	}
	if (half_shell != 0.0) {
		float detached = half_shell * separation;
		float graphite = dot(painted.rgb, vec3(0.30, 0.59, 0.11)) * 0.21 + 0.38
			+ sin(p.y * 137.0 + p.x * 54.0) * 0.06;
		painted.a *= smoothstep(-0.010, 0.011, detached);
		painted.a *= 1.0 - smoothstep(graphite, graphite + 0.35, released + (p.y - 0.50) * 0.19);
		float curl = exp(-abs(separation) * 40.0);
		painted.rgb = mix(painted.rgb, vec3(0.89, 0.85, 0.74), 0.76 * curl);
	}
	COLOR = vec4(painted.rgb, painted.a * opacity);
}
