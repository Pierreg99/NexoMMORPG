shader_type spatial;
// Iris pigmentation, a dark limbus, pupils adapted to each species and a small sky reflection.
// Zooming out fades the fine radial detail. The catchlight stays on the cornea during blinks.
uniform vec4 iris : source_color;
uniform float light = 0.0;
uniform vec2 pupil = vec2(.5, .55);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float px = clamp(fwidth(r), .015, .35);
	float pigment = sin(atan(p.y, p.x + .00001) * 29.0 + r * 2.2);
	float ring = smoothstep(.60, .85, r);
	float opening = smoothstep(1.0 - px, 1.0 + px, length(p / pupil));
	float mask = (1.0 - ring) * opening;
	vec3 color = iris.rgb * (1.0 + pigment * .16 * (1.0 - smoothstep(.02, .14, px)));
	color *= mix(1.0, .23, smoothstep(.0, .72, p.y));
	ALBEDO = mix(vec3(.012, .009, .008), color, mask);
	ROUGHNESS = .18;
	SPECULAR = .54;
	float glint = 1.0 - smoothstep(.09, .11 + px, length(p - vec2(.19, .28)));
	EMISSION = color * light * mask + vec3(.95, .98, 1.0) * glint * (1.0 - smoothstep(.1, .34, px));
}
