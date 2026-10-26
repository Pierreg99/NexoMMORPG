shader_type spatial;
render_mode cull_back;
// Hide of the procedural animals (scripts/beast.gd): fur, wet scaled skin and iridescent chitin.
// Vertex colour: R belly / pale patches, G dark markings, B glow mask (ember cracks, bioluminescence),
// A fur length. UV runs around the body (u) and along it (v), so fur strands lie along v.

uniform int mode = 0; // 0 fur, 1 skin, 2 chitin
uniform vec4 base_color : source_color = vec4(.6, .33, .14, 1.0);
uniform vec4 belly_color : source_color = vec4(.92, .88, .82, 1.0);
uniform vec4 mark_color : source_color = vec4(.08, .06, .05, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, .4, .1, 1.0);
uniform float glow = 0.0;
uniform float density = 50.0;
uniform float spots = 0.0;
uniform float sheen = .3;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = .5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= .5; }
	return v;
}

void fragment() {
	float belly = COLOR.r;
	float mark = COLOR.g;
	float glow_mask = COLOR.b;
	float fur = COLOR.a;
	vec3 col = mix(base_color.rgb, belly_color.rgb, belly);
	col = mix(col, mark_color.rgb, mark);
	vec3 n = vec3(0.0, 0.0, 1.0);
	float rough = .85;
	float spec = .3;
	float metal = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (mode == 0) {
		// Fur: fine strands along the body, clumps, lighter tips and a soft sheen at grazing angles.
		vec2 f = vec2(UV.x * density * 2.2, UV.y * density * .3 / max(.4, fur));
		float strand = noise(f) * .6 + noise(f * 2.7 + 3.1) * .4;
		float clump = fbm(UV * vec2(9.0, 3.0));
		col *= mix(.68, 1.18, strand) * mix(.88, 1.1, clump);
		col = mix(col, col * 1.3 + .02, smoothstep(.62, 1.0, strand) * .45);
		float dx = noise(f + vec2(.2, 0.0)) - noise(f - vec2(.2, 0.0));
		n = normalize(vec3(dx * 1.6, 0.0, 1.0));
		rough = .92;
		spec = .2;
		col += mix(col, vec3(1.0), .3) * fres * sheen;
	} else if (mode == 1) {
		// Wet skin with small scales and a spotted pattern.
		vec2 g = UV * vec2(density, density * .5);
		vec2 cell = fract(g + vec2(floor(g.y) * .5, 0.0)) - .5;
		float scale = smoothstep(.5, .15, length(cell));
		n = normalize(vec3(cell * (1.0 - scale) * 1.4, 1.0));
		float sp = smoothstep(.56, .72, fbm(UV * vec2(7.0, 3.5)));
		col = mix(col, mark_color.rgb, sp * spots);
		glow_mask *= sp;
		col *= mix(.78, 1.04, scale);
		rough = .3;
		spec = .55;
	} else {
		// Chitin: glossy shell with thin-film iridescence and fine punctures.
		float pits = smoothstep(.75, .95, noise(UV * density * 3.0));
		n = normalize(vec3((noise(UV * density * 3.0 + .3) - .5) * .3, (noise(UV * density * 3.0 - .3) - .5) * .3, 1.0));
		vec3 film = .5 + .5 * cos(6.2831 * (fres * 1.3 + UV.y * .4 + vec3(0.0, .33, .67)));
		col = mix(col, col * film * 2.2, .55 * (1.0 - belly));
		col *= 1.0 - pits * .25;
		rough = .16;
		spec = .75;
		metal = .2;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL_MAP = n * .5 + .5;
	float cracks = smoothstep(.55, .7, fbm(UV * vec2(10.0, 4.0) + vec2(0.0, TIME * .05)));
	float pulse = .75 + .25 * sin(TIME * 2.3 + UV.y * 9.0);
	EMISSION = glow_color.rgb * glow_mask * glow * (mode == 0 ? cracks : 1.0) * pulse;
}
