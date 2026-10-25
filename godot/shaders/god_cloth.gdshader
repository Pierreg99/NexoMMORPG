shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Heavy woven cloth for the Hypergods' robes and capes: a fabric weave normal, a darker lining on the
// back faces, a gold-embroidered border near the hem, and a slow wind sway that grows toward the free
// edge (UV.y 0 at the fixed edge, 1 at the hem).

uniform vec4 cloth_color : source_color = vec4(.2, .1, .3, 1.0);
uniform vec4 lining_color : source_color = vec4(.08, .05, .1, 1.0);
uniform vec4 trim_color : source_color = vec4(.85, .66, .28, 1.0);
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sway = .3;
uniform float motion = 1.0;
uniform vec2 weave_scale = vec2(6.0, 8.0);

void vertex() {
	float free_end = UV.y * UV.y * sway * motion;
	VERTEX.z += sin(TIME * 1.4 + UV.x * 7.0 + UV.y * 3.0) * .22 * free_end;
	VERTEX.x += sin(TIME * .9 + UV.y * 4.0 + UV.x * 2.0) * .08 * free_end;
}

void fragment() {
	vec3 base = FRONT_FACING ? cloth_color.rgb : lining_color.rgb;
	// Embroidered border: two bands near the hem with a running meander between them.
	float band = smoothstep(.9, .91, UV.y) * (1.0 - smoothstep(.975, .985, UV.y));
	float meander = step(.5, fract(UV.x * 24.0 + step(.5, fract(UV.y * 60.0)) * .5)) * smoothstep(.93, .935, UV.y) * (1.0 - smoothstep(.955, .96, UV.y));
	float trim = max(band - meander, 0.0);
	base *= .78 + .22 * (1.0 - UV.y);
	ALBEDO = mix(base, trim_color.rgb, trim);
	METALLIC = trim * .8;
	ROUGHNESS = mix(.82, .35, trim);
	NORMAL_MAP = texture(weave, UV * weave_scale).rgb;
	NORMAL_MAP_DEPTH = mix(.8, .3, trim);
	RIM = .35;
	RIM_TINT = .6;
}
