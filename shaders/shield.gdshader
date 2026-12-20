shader_type spatial;
render_mode unshaded, depth_draw_never;

void fragment() {
	float rim = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float bands = smoothstep(0.93, 1.0, cos(UV.y * 44.0));
	ALBEDO = mix(vec3(0.08, 0.85, 1.0), vec3(0.86, 1.0, 1.0), rim * rim);
	ALPHA = 0.09 + 0.88 * rim * rim + 0.12 * bands;
}
