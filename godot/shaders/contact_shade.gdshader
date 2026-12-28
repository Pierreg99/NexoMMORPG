shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// A short-radius ambient occlusion pass for desktop GL Compatibility. Read
// opaque depth only, then blend before water, glass, particles and the HUD.
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Godot's Compatibility renderer uses reverse Z and NDC depth in [-1, 1].
vec3 position_at(vec2 uv, mat4 inv_proj) {
	float depth = textureLod(opaque_depth, uv, 0.0).r;
	vec4 view = inv_proj * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
	return view.xyz / max(view.w, 0.00001);
}

void fragment() {
	vec3 p = position_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 normal = normalize(cross(dFdx(p), dFdy(p)));
	if (p.z < -55.0) discard;
	if (dot(normal, p) > 0.0) normal = -normal;
	// Follow the projection as the player changes field of view or resolution.
	float radius = clamp(-0.085 * p.z, 0.20, 1.05);
	float scale = radius * 0.5 / max(0.1, -p.z);
	vec2 extent = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * scale;
	float angle = 6.283185 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec2 axis = vec2(cos(angle), sin(angle));
	mat2 golden = mat2(vec2(-0.73737, 0.67549), vec2(-0.67549, -0.73737));
	float shade = 0.0;
	for (int i = 0; i < 12; i++) {
		float offset = (float(i) + 0.5) / 12.0;
		vec3 delta = position_at(SCREEN_UV + axis * extent * offset, INV_PROJECTION_MATRIX) - p;
		float dist2 = max(dot(delta, delta), 0.000001);
		float facing = max(dot(normal, delta) * inversesqrt(dist2) - 0.09, 0.0);
		shade += facing * max(1.0 - dist2 / (radius * radius), 0.0);
		axis = golden * axis;
	}
	ALBEDO = vec3(0.012, 0.018, 0.027);
	ALPHA = min(0.42, shade * (1.7 / 12.0)) * (1.0 - smoothstep(25.0, 55.0, -p.z));
}
