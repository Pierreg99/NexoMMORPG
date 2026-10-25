shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
// Inverted-hull ink line for the anime characters: the back faces, pushed out along the normal,
// draw a thin dark-violet contour around every part.

uniform vec4 ink : source_color = vec4(0.16, 0.09, 0.2, 1.0);
uniform float width = 0.008;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = ink.rgb;
}
