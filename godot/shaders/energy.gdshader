shader_type spatial;
render_mode unshaded;

uniform vec4 tint : source_color = vec4(0.3, 0.9, 1.0, 1.0);

void fragment() {
	// View-dependent shading preserves curved volume and saturated energy in GLES3.
	// No flashes, screen-space bloom or additional material passes are required.
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = (1.0 - facing) * (1.0 - facing);
	float core = pow(facing, 12.0);
	ALBEDO = tint.rgb * (0.62 + 0.28 * rim) + vec3(0.14) * core;
	EMISSION = tint.rgb * 0.12;
}
