shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

// The same opaque mask shapes the silhouette and casts shadows; no sorting pass.
uniform sampler2D branch_map : source_color, filter_linear_mipmap, repeat_disable;
uniform bool fir = false;
uniform bool grass = false;
uniform float sway_height = 9.0;
uniform bool motion_enabled = true;
uniform float wind_seconds = 0.0;
varying float tip;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.a * 6.2831 + origin.x * 0.13 + origin.z * 0.11;
	tip = clamp(VERTEX.y / sway_height, 0.0, 1.0);
	float t = motion_enabled ? wind_seconds : 0.0;
	float gust = sin(t * 1.3 + phase) * 0.7 + sin(t * 2.9 + phase * 1.7) * 0.3;
	float flex = fir ? (0.8 - UV.y) : UV.x;
	float bend = pow(tip, 1.6) * (grass ? 0.12 : 0.05 + flex * 0.16);
	VERTEX.xz += vec2(1.0, 0.45 * cos(phase)) * bend * gust;
	COLOR.rgb *= INSTANCE_CUSTOM.rgb * 2.0;
}

void fragment() {
	vec4 twig = texture(branch_map, UV);
	// Preserve fine sprays as mip filtering averages needles with the gaps.
	float far_blend = smoothstep(4.0, grass ? 25.0 : 55.0, length(VERTEX));
	if (twig.a < mix(0.33, 0.10, far_blend)) discard;
	if (grass) {
		// The upright normals on crossed blades must stay on the lit side,
		// even on the back of a card.
		if (!FRONT_FACING) NORMAL = -NORMAL;
		// Respect the biome tint, including dry, frosted and otherworldly grasses.
		float fiber = dot(twig.rgb, vec3(0.25, 0.65, 0.10));
		ALBEDO = COLOR.rgb * (0.29 + fiber * 1.18) * (0.74 + tip * 0.26);
	} else {
		vec3 leaf = twig.rgb * COLOR.rgb * (fir ? 2.6 : 1.75);
		float frost = COLOR.a * smoothstep(0.24, 0.79, twig.a + far_blend * 0.28);
		ALBEDO = mix(leaf, vec3(0.65, 0.73, 0.78), frost);
	}
	ROUGHNESS = 0.91;
	BACKLIGHT = ALBEDO * 0.24;
}
