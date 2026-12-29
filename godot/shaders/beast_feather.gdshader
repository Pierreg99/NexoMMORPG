shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// The overlapping vanes keep their width until the dark terminal band.
uniform vec4 base_color : source_color;
uniform vec4 belly_color : source_color;
uniform vec4 mark_color : source_color;

void fragment() {
	float across = abs(UV.x-.5)*2.0;
	float v = UV.y;
	float width = .91 + .1*sin(v*3.14) - .88*smoothstep(.86,1.02,v);
	float line = v + .092*across;
	float detail = 1.0 - smoothstep(.015,.083, fwidth(line));
	if (across > width) discard;
	vec3 col = mix(base_color.rgb,belly_color.rgb,COLOR.r*.66);
	col = mix(col,mark_color.rgb,COLOR.g*smoothstep(.34,.83,v));
	float stripe = smoothstep(.04,.31,fract(line*4.3)) * .223;
	float shaft = 1.0 - smoothstep(.0,.076,across);
	col *= 1.0 - stripe + .09*sin(line*198.0)*detail;
	col += belly_color.rgb * (.055*shaft + .27*smoothstep(.86,.95,v));
	ALBEDO = col;
	ROUGHNESS = .78;
	SPECULAR = .23;
	NORMAL_MAP = normalize(vec3((UV.x-.5)*.49, sin(line*198.0)*.05*detail,1.0))*.5+.5;
	BACKLIGHT = col*.26;
}
