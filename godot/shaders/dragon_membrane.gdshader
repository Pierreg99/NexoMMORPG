shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Wing membrane. UV.x runs across the four panels (panel index + u) / 4, UV.y from the wrist (0) to the
// trailing edge (1). Veins fan out from the wrist with fine capillaries; the trailing edge is torn and
// pierced (alpha scissor); light shining through from behind tints the membrane (custom light).

uniform vec4 membrane_color : source_color = vec4(.3, .06, .03, 1.0);
uniform vec4 vein_color : source_color = vec4(.08, .02, .02, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, .4, .1, 1.0);
uniform float translucency = .75;
uniform float tatter = 1.0;
uniform float ember = .2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float panel = UV.x * 4.0;
	float u = fract(panel);
	float t = UV.y;
	float veins = 0.0;
	for (int k = 1; k < 4; k++) {
		float center = float(k) / 4.0 + .05 * sin(t * 9.0 + float(k) * 2.1 + floor(panel) * 1.7) * t;
		veins = max(veins, smoothstep(.018 + .012 * (1.0 - t), 0.0, abs(u - center)) * (1.0 - t * .55));
	}
	float capillary = smoothstep(.045, 0.0, abs(noise(vec2(UV.x * 44.0, t * 11.0)) - .5));
	veins = max(veins, capillary * .5 * t);
	// Torn trailing edge and a few holes, never right next to the finger bones.
	float rag = noise(vec2(UV.x * 30.0, 3.0)) * .65 + noise(vec2(UV.x * 85.0, 7.0)) * .35;
	float keep = t > 1.0 - tatter * .2 * rag * smoothstep(.0, .12, u) * smoothstep(1.0, .88, u) ? 0.0 : 1.0;
	float hole = noise(UV * vec2(30.0, 10.0));
	keep *= (hole > .86 && t > .45 && u > .18 && u < .82) ? 0.0 : 1.0;
	ALPHA = keep;
	ALPHA_SCISSOR_THRESHOLD = .5;
	float stain = noise(UV * vec2(12.0, 4.0)) * .3 + .85;
	// Thicker and darker near the bones and the body, thinner toward the trailing edge.
	float thin = clamp(t * .85 + min(u, 1.0 - u) * .6, 0.0, 1.0);
	vec3 skin = mix(membrane_color.rgb * .45, membrane_color.rgb, thin);
	skin = mix(skin, vec3(dot(skin, vec3(.33))), .18);
	ALBEDO = mix(skin * stain, vein_color.rgb, veins * .8);
	ROUGHNESS = .62;
	EMISSION = ember_color.rgb * veins * ember * .5;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float through = max(-ndl, 0.0) * translucency;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (max(ndl, 0.0) + through) / PI;
}
