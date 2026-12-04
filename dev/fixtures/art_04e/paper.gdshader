shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D duff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fill = vec3(0.71, 0.72, 0.69);
uniform vec3 air : source_color = vec3(0.58, 0.64, 0.67);
uniform float wet = 0.0;

varying vec3 metre;
varying vec4 recipe;

void vertex() {
	metre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	recipe = COLOR;
}

void fragment() {
	vec2 p = metre.xz;
	vec2 across = mat2(vec2(0.771, 0.637), vec2(-0.637, 0.771)) * p;
	vec3 leaf = texture(duff, across * 0.49 + vec2(0.27, 0.61)).rgb;
	vec3 lichen = texture(moss, p * 0.62 + vec2(0.33, 0.77)).rgb;
	vec3 slate_ink = texture(slate, p * 0.44).rgb * vec3(0.88, 0.94, 0.97);
	vec3 scuff = texture(paper, across * 0.38 + vec2(0.56, 0.26)).rgb;
	float tooth = (leaf.r - leaf.b) * 0.48 + (scuff.r - scuff.b) * 0.42 - 0.11;
	float marks = 0.5 + 0.5 * sin(p.x * 0.49 + sin(p.y * 0.22) * 0.85) * cos(p.y * 0.44 - p.x * 0.32);
	float exposed = smoothstep(0.04, 0.94, clamp(recipe.r + tooth * 0.46, 0.0, 1.0));
	float moss_veil = smoothstep(0.37, 0.92, recipe.g + lichen.g * 0.22) * (0.75 + marks * 0.20);
	vec3 ink = mix(leaf * vec3(0.97, 0.96, 0.98), lichen * vec3(0.89, 0.99, 0.94), moss_veil);
	ink = mix(ink, slate_ink, recipe.b * (0.48 + 0.52 * marks));
	ink = mix(ink, scuff * vec3(1.02, 1.00, 0.95), exposed);
	float contact = 1.0 - 0.38 * pow(recipe.a, 0.86);
	ink *= contact * (0.89 + marks * 0.19) * (1.0 - wet * (0.04 + recipe.g * 0.14));
	float fog = smoothstep(29.0, 64.0, distance(metre, CAMERA_POSITION_WORLD)) * 0.82;
	ALBEDO = ink * (1.0 - 0.73 * fog);
	EMISSION = ink * fill * 0.78 * (1.0 - 0.60 * fog) + air * fog * (0.25 + fill * 0.13);
}

void light() {
	float incident = max(0.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += incident * ATTENUATION * LIGHT_COLOR / PI * 1.17;
}
