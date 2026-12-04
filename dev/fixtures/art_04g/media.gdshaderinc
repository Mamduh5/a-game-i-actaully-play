#include "res://dev/fixtures/art_04f/canopy.gdshaderinc"

uniform int study = 1;
uniform int inspection = 0;
uniform vec3 fill = vec3(0.71, 0.72, 0.69);
uniform vec3 air : source_color = vec3(0.44, 0.51, 0.56);
uniform vec3 sun_axis = vec3(0.3, 0.8, 0.5);
uniform vec3 traveler;
uniform vec3 viewpoint;
uniform float wet = 0.0;

float value_of(vec3 pigment) {
	return dot(pigment, vec3(0.2126, 0.7152, 0.0722));
}

bool drawn() {
	return study == 1 || study == 3;
}

bool hatched() {
	return study >= 2;
}

float reveal(vec3 point, float stop, float bottom, float top, vec3 stretch) {
	vec3 eye = traveler - viewpoint;
	vec3 hit = point - viewpoint;
	float t = dot(hit, eye) / max(1.0, dot(eye, eye));
	float radius = length((hit - eye * t) * stretch) / max(t, 0.24);
	return t > 0.0 && t < stop ? 1.0 - smoothstep(bottom, top, radius) : 0.0;
}

float wash_depth(vec3 point) {
	float d = distance(point, viewpoint);
	return 0.88 * smoothstep(29.5, 59.0, d) * air_strength;
}

vec3 painted_fill(vec3 pigment, float shade, float distance_wash, float weight) {
	vec3 temperature = mix(vec3(1.035, 1.00, 0.96), vec3(0.76, 0.89, 1.055), shade);
	vec3 local = pigment * fill * temperature * weight;
	vec3 distant = air * (0.38 + fill * 0.28);
	return mix(local, distant, distance_wash);
}
