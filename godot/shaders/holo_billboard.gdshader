shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Holo billboard: scrolling glyph columns in a bright frame with scanlines, all procedural.
// Additive, so it reads as projected light and needs no texture.

uniform vec4 tint : source_color = vec4(0.31, 0.95, 1.0, 1.0);
uniform float motion = 1.0;
uniform float columns = 18.0;
uniform float rows = 10.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 grid = vec2(UV.x * columns, UV.y * rows + TIME * motion * 1.4);
	vec2 cell = floor(grid);
	vec2 local = fract(grid);
	float glyph = step(0.42, hash(cell)) * step(0.16, local.x) * step(local.x, 0.84) * step(0.22, local.y) * step(local.y, 0.78);
	float frame = 1.0 - step(0.025, UV.x) * step(UV.x, 0.975) * step(0.035, UV.y) * step(UV.y, 0.965);
	float scan = 0.65 + 0.35 * sin(UV.y * 140.0 - TIME * motion * 5.0);
	ALBEDO = tint.rgb * (glyph * 0.5 * scan + frame * 1.1 + 0.05);
}
