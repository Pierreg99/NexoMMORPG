shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.25, 0.75, 1.0, 1.0);
uniform float animation_seconds = 0.0;
uniform bool motion_enabled = true;

void fragment() {
	float t = motion_enabled ? animation_seconds * 0.12 : 0.0;
	vec2 cells = abs(fract(UV * vec2(14.0, 10.0)) - 0.5);
	float grid = smoothstep(0.45, 0.49, max(cells.x, cells.y));
	float wave = 0.5 + 0.5 * sin(UV.y * 12.0 - t);
	float edge = smoothstep(0.0, 0.1, UV.x) * smoothstep(0.0, 0.1, 1.0-UV.x);
	edge *= smoothstep(0.0, 0.1, UV.y) * smoothstep(0.0, 0.1, 1.0-UV.y);
	ALBEDO = tint.rgb;
	ALPHA = edge * (0.035 + grid * 0.22) * (0.7 + wave * 0.3);
}
