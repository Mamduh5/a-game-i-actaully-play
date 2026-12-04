uniform float phase = 0.0;
uniform float air_strength = 1.0;
uniform bool reduced = false;
uniform vec4 canopy_centre[7];
uniform vec2 canopy_form[7];

float canopy_cover(vec2 at) {
	float cover = 0.0;
	for (int i = 0; i < 7; i++) {
		vec4 silhouette = canopy_centre[i];
		vec2 offset = at - silhouette.xy;
		offset.x += offset.y * canopy_form[i].y;
		vec2 p = offset / max(vec2(0.1), silhouette.zw);
		float shape = dot(p, p);
		cover = max(cover, (1.0 - smoothstep(0.30, 1.25, shape)) * canopy_form[i].x);
	}
	return cover;
}

float vault_air(vec3 point, vec3 camera) {
	float d = distance(point, camera);
	float density = 0.93 * smoothstep(31.0, 58.0, d);
	return density * air_strength;
}

// Paper grain breaks the two transition edges and the occlusion cutaway.
float stipple(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715))));
}
