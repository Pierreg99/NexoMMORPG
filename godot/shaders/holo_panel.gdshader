shader_type canvas_item;
// Holo glass for interface panels: fine scanlines and a slow light sweep over the panel's own
// background. Children keep their own material, so text stays crisp.

uniform vec4 accent : source_color = vec4(0.31, 0.95, 1.0, 1.0);
uniform float motion = 1.0;

void fragment() {
	vec4 base = COLOR;
	float scan = 0.5 + 0.5 * sin(FRAGCOORD.y * 2.2);
	float band = 1.0 - abs(fract(SCREEN_UV.y * 0.35 - TIME * 0.035 * motion) * 2.0 - 1.0);
	float sweep = smoothstep(0.9, 1.0, band);
	base.rgb += accent.rgb * (scan * 0.022 + sweep * 0.055) * base.a;
	COLOR = base;
}
