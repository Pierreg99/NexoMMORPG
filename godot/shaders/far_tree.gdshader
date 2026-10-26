shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Forest silhouettes for the distant wilds (wild_flora.gd). The near trees take over inside fade_start:
// distant ones dissolve there with a dithered fade instead of popping. Colour comes from the vertex
// colour, varied per instance by the custom data.

uniform float fade_start = 150.0;
uniform float fade_width = 40.0;
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
varying float shade;

void vertex() {
	shade = 0.82 + INSTANCE_CUSTOM.r * 0.36;
}

void fragment() {
	float t = clamp((length(VERTEX) - fade_start) / fade_width, 0.0, 1.0);
	float threshold = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (t < threshold) discard;
	ALBEDO = COLOR.rgb * shade;
	ROUGHNESS = 0.92;
	EMISSION = glow.rgb * COLOR.a;
}
