shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Trace visibility of a disk of sky in addition to the directional sun.
// Each moving part's bounding ellipsoid is a unit sphere in its local space.
uniform float ground_y;
const float SKY_RADIUS = 0.13;
const int SAMPLES = 24;
varying mat3 to_local;
varying vec3 origin;

void vertex() {
	mat3 axes = mat3(MODEL_MATRIX);
	to_local = inverse(axes);
	float height = MODEL_MATRIX[3].y - ground_y - 0.01;
	// Cover only the projected ellipsoid plus its maximum penumbra.
	mat3 rows = transpose(axes);
	vec2 span = vec2(length(rows[0]), length(rows[2]));
	span += (height + length(rows[1])) * SKY_RADIUS;
	vec2 offset = VERTEX.xy * 2.0 * span;
	origin = to_local * vec3(offset.x, -height, offset.y);
	VERTEX = origin;
}

void fragment() {
	float blocked = 0.0;
	// A fixed sunflower pattern keeps the penumbra stable as the camera moves.
	for (int i = 0; i < SAMPLES; i++) {
		float angle = float(i) * 2.399963;
		vec2 disk = vec2(cos(angle), sin(angle)) * sqrt((float(i) + 0.5) / float(SAMPLES));
		vec3 ray = to_local * vec3(disk.x * SKY_RADIUS, 1.0, disk.y * SKY_RADIUS);
		float t = max(0.0, -dot(origin, ray) / dot(ray, ray));
		vec3 nearest = origin + ray * t;
		// Rays passing through the edge of the proxy are only partially blocked.
		blocked += 1.0 - smoothstep(0.55, 1.0, dot(nearest, nearest));
	}
	ALBEDO = vec3(0.012, 0.018, 0.065);
	ALPHA = blocked * (0.38 / float(SAMPLES));
}
