shader_type spatial;
render_mode specular_disabled;

uniform float scroll;
uniform int zone;
varying vec2 field;

void vertex() {
	field = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Distance from the center of the nearest cell in a hexagonal grid.
float hexagon(vec2 p) {
	vec2 pitch = vec2(1.0, 1.73205);
	vec2 a = mod(p, pitch) - 0.5 * pitch;
	vec2 b = mod(p + 0.5 * pitch, pitch) - 0.5 * pitch;
	vec2 q = abs(dot(a, a) < dot(b, b) ? a : b);
	return max(q.x, dot(q, vec2(0.5, 0.866025)));
}

void fragment() {
	vec2 p = field - vec2(0.0, scroll);
	// Broad patches of sunlight drift under the player with the flower beds.
	float light = sin(p.x * 0.62 + sin(p.y * 0.65)) * cos(p.y * 0.57);
	light += 0.43 * sin(p.x * 1.74 + p.y * 0.72) * sin(p.y * 1.43 - p.x);
	float verge = smoothstep(5.0, 13.0, abs(p.x) + light);
	// Match the level order in BeeRun. Keep the central flight lanes quiet.
	if (zone == 1) {
		float wave = sin(p.y * 5.0 + sin(p.x * 1.7 + scroll * 0.7) + light);
		float glint = smoothstep(0.87, 1.0, wave) * smoothstep(0.0, 1.0, light);
		ALBEDO = vec3(0.036, 0.245, 0.405) + vec3(0.02, 0.052, 0.065) * light
				+ vec3(0.012, 0.18, 0.18) * verge + vec3(0.06, 0.13, 0.14) * glint;
	} else if (zone == 2) {
		float cell = hexagon(p / 1.62);
		float rim = smoothstep(0.39, 0.47, cell) - 0.65 * smoothstep(0.47, 0.5, cell);
		ALBEDO = vec3(0.29, 0.127, 0.085) + vec3(0.04, 0.023, 0.005) * light
				+ vec3(0.135, 0.076, 0.012) * rim + vec3(0.14, 0.055, 0.008) * verge;
	} else if (zone == 3) {
		float mist = sin(0.6 * p.x + light + scroll * 0.3) * cos(p.y * 0.35);
		ALBEDO = vec3(0.107, 0.081, 0.235) + vec3(0.043, 0.026, 0.075) * light
				+ vec3(0.015, 0.052, 0.074) * mist + vec3(0.08, 0.0, 0.07) * verge;
	} else if (zone == 4) {
		vec2 facet = fract(vec2(p.x * 0.33 + p.y * 0.23, p.x * 0.33 - p.y * 0.23));
		float plane = min(facet.x, facet.y) + 0.23 * step(facet.x, facet.y);
		float vein = 1.0 - smoothstep(0.0, 0.018, min(facet.x, facet.y));
		ALBEDO = vec3(0.038, 0.105, 0.204) + vec3(0.01, 0.05, 0.09) * light
				+ vec3(0.021, 0.092, 0.115) * (plane + vein * (0.18 + verge));
	} else if (zone == 5) {
		// Anchor cobwebs to the sides, leaving the center open for enemy fire.
		vec2 q = vec2(abs(p.x) - 11.4, mod(p.y + 7.0, 14.0) - 7.0);
		float spokes = abs(sin(atan(q.y, q.x) * 6.0));
		float thread = abs(fract(length(q) * (1.0 + 0.035 * spokes) * 0.84) - 0.5);
		float silk = 1.0 - smoothstep(0.01, 0.047, min(thread, spokes * length(q) / 6.0));
		ALBEDO = vec3(0.145, 0.058, 0.116) + vec3(0.038, 0.014, 0.032) * light
				+ vec3(0.165, 0.125, 0.14) * silk * (1.0 - smoothstep(3.2, 7.0, length(q)));
	} else if (zone == 6) {
		vec2 stone = p + vec2(sin(p.y + light), sin(p.x * 1.57 + light)) * 0.46;
		float crack = smoothstep(0.432, 0.505, hexagon(stone / 2.9));
		float lava = (0.32 + verge) * crack * (0.84 + 0.16 * sin(scroll * 1.2 + p.x));
		ALBEDO = vec3(0.165, 0.082, 0.135) + vec3(0.051, 0.013, 0.03) * light
				+ vec3(0.47, 0.17, 0.023) * lava;
	} else {
		vec3 grass = mix(vec3(0.078, 0.32, 0.305), vec3(0.064, 0.23, 0.21), verge);
		ALBEDO = grass + vec3(0.016, 0.04, 0.027) * light;
	}
	ROUGHNESS = 1.0;
}
