shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Feather cards of the procedural raptor (scripts/beast.gd). UV: u across the feather, v from quill to tip.
// The outline is cut in the shader: a vane that widens from the quill and rounds off at the tip, with
// a darker shaft, barbs and the odd split. Vertex colour R pale (underside/head), G dark bands and tips.

uniform vec4 base_color : source_color = vec4(.36, .24, .14, 1.0);
uniform vec4 belly_color : source_color = vec4(.92, .9, .84, 1.0);
uniform vec4 mark_color : source_color = vec4(.12, .08, .05, 1.0);

float hash(float x) { return fract(sin(x * 91.3) * 43758.5); }

void fragment() {
	float across = abs(UV.x - .5) * 2.0;
	float v = UV.y;
	float width = smoothstep(0.0, .18, v) * (1.0 - smoothstep(.72, 1.0, v) * .9) + .06;
	float split = step(.93, hash(floor(v * 14.0) + floor(UV.x * 2.0) * 7.0)) * step(.35, v) * step(.55, across);
	if (across > width || split > .5) discard;
	vec3 col = mix(base_color.rgb, belly_color.rgb, COLOR.r);
	col = mix(col, mark_color.rgb, COLOR.g);
	float bands = smoothstep(.45, .55, fract(v * 4.0 + across * .2)) * .18;
	float barbs = .5 + .5 * sin(v * 140.0 + across * 40.0);
	float shaft = 1.0 - smoothstep(.0, .07, across);
	col *= (1.0 - bands) * mix(.82, 1.05, barbs);
	col = mix(col, col * .55 + vec3(.03), shaft);
	ALBEDO = col;
	ROUGHNESS = .78;
	SPECULAR = .25;
	NORMAL_MAP = normalize(vec3((UV.x - .5) * .6, sin(v * 140.0 + across * 40.0) * .08, 1.0)) * .5 + .5;
	BACKLIGHT = col * .25;
}
