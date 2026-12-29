shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A single instanced pass for small ground contacts on the automatic
// phone profile. No texture, light, shadow map, scene or depth sampling.
varying float strength;

void vertex() {
	float distance_to_view = length(MODELVIEW_MATRIX[3].xyz);
	strength = INSTANCE_CUSTOM.x * (1.0 - smoothstep(25.0, 40.0, distance_to_view));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shade = max(0.0, 1.0 - dot(p, p));
	ALBEDO = vec3(.009, .008, .006);
	ALPHA = strength * shade * shade;
}
