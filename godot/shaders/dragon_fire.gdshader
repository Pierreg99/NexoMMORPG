shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Dragon breath on an open cone (UV.y 0 at the mouth, 1 at the far end): turbulent flame tongues
// scrolling outward, a white-hot core near the mouth turning to the ember colour and then to dark
// smoke, soft silhouette edges, and `life` for the fade in and out.

uniform vec4 ember_color : source_color = vec4(1.0, .4, .1, 1.0);
uniform float life = 1.0;
uniform float speed = 5.0;
uniform float heat = 1.6;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * .1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = .55;
	for (int k = 0; k < 4; k++) {
		v += noise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= .5;
	}
	return v;
}

void fragment() {
	float along = UV.y;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec2 q = vec2(UV.x * 7.0, along * 4.0 - TIME * speed);
	float tongues = fbm(q + vec2(fbm(q * .7 + TIME * .6) * 1.5, 0.0));
	// Separate tongues of flame, soft at the silhouette, white-hot only right at the jaws.
	float flame = smoothstep(.48, .92, tongues + (1.0 - along) * .28) * pow(facing, 2.2);
	vec3 hot = mix(vec3(1.0, .9, .7), ember_color.rgb, smoothstep(.0, .14, along));
	vec3 color = mix(hot, ember_color.rgb * .15, smoothstep(.5, 1.0, along));
	float tail = (1.0 - smoothstep(.75, 1.0, along)) * smoothstep(0.0, .05, along);
	ALBEDO = color * flame * life * heat * tail;
}
