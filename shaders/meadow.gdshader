shader_type spatial;
render_mode specular_disabled;

uniform float scroll;
varying vec2 field;

void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = field - vec2(0.0, scroll);
	// Broad patches of sunlight drift under the player with the flower beds.
	float light = sin(p.x * 0.62 + sin(p.y * 0.65)) * cos(p.y * 0.57);
	light += 0.43 * sin(p.x * 1.74 + p.y * 0.72) * sin(p.y * 1.43 - p.x);
	float verge = smoothstep(5.0, 13.0, abs(p.x) + light);
	vec3 grass = mix(vec3(0.078, 0.32, 0.305), vec3(0.064, 0.23, 0.21), verge);
	ALBEDO = grass + vec3(0.016, 0.04, 0.027) * light;
	ROUGHNESS = 1.0;
}
