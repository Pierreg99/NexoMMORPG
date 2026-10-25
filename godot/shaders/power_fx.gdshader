shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Additive energy for ability effects: bright silhouette edges, travelling bands and a fade that
// the effect animates to zero. Additive blending needs no sorting and stays cheap on mobile GPUs.

uniform vec4 tint : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float fade = 1.0;
uniform float bands = 0.0;
uniform float speed = 4.0;

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 2.0);
	float stripe = mix(1.0, 0.55 + 0.45 * sin(UV.y * 24.0 - TIME * speed), bands);
	ALBEDO = tint.rgb * (0.28 + 1.15 * rim) * stripe * fade;
}
