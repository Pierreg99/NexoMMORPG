shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Overlay pass for imported actors: an additive fresnel rim in the actor's role colour that lifts
// silhouettes off the terrain, with an optional slow pulse for bosses. It is drawn on the mesh's own
// geometry (material_overlay), so skinned characters, dragons and creatures keep their animation.

uniform vec4 tint : source_color = vec4(0.31, 0.95, 1.0, 1.0);
uniform float power = 2.6;
uniform float strength = 0.6;
uniform float pulse = 0.0;
uniform float motion = 1.0;

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, power);
	float beat = 1.0 + pulse * 0.35 * sin(TIME * 3.2 * motion);
	ALBEDO = tint.rgb * rim * strength * beat;
}
