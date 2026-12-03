shader_type canvas_item;

uniform vec2 reveal_center = vec2(0.5);
uniform vec2 reveal_radius = vec2(0.1);
uniform float reveal_strength = 0.0;

void fragment() {
	float distance_from_actor = length((UV - reveal_center) / reveal_radius);
	float blend = (1.0 - smoothstep(0.58, 1.15, distance_from_actor)) * reveal_strength;
	COLOR.a *= 1.0 - 0.76 * blend;
}
