shader_type spatial;
render_mode cull_back;
// Vertex masks: pale coat, dark markings, luminous markings, fibre length.
// Modes: guard hairs, scales, beetle wing cases, amphibian skin.
uniform int mode = 0;
uniform vec4 base_color : source_color;
uniform vec4 belly_color : source_color;
uniform vec4 mark_color : source_color;
uniform vec4 glow_color : source_color;
uniform float glow = 0.0;
uniform float density = 50.0;
uniform float spots = 0.0;
uniform float seed = 0.0;
uniform bool fine = true;
uniform bool still = false;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV + vec2(seed, .31*seed);
	float belly = COLOR.r;
	float mark = COLOR.g;
	float glow_mask = COLOR.b;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float detail = 1.0 - smoothstep(.35, 1.5, length(fwidth(UV)) * density);
	float mottling = noise(p * vec2(13.0, 6.0)) - .5;
	vec3 col = mix(base_color.rgb, belly_color.rgb, clamp(belly + mottling * belly * (1.0 - belly), 0.0, 1.0));
	col = mix(col, mark_color.rgb, mark);
	vec3 n = vec3(0.0, 0.0, 1.0);
	float rough = .9;
	float spec = .2;
	float metal = 0.0;
	if (mode == 0) {
		// Fine grain fades into larger locks with distance. No animated noise on natural fur.
		if (spots > 0.0) {
			vec2 grid = p * vec2(15.0, 17.0);
			grid.y += floor(grid.x) * .5;
			float a = hash(floor(grid));
			vec2 offset = (vec2(a, hash(floor(grid) + vec2(4.0, 7.0))) - .5) * .48;
			float dot_size = length(fract(grid) - .5 + offset);
			float cream = 1.0 - smoothstep(.10, .26, dot_size);
			col = mix(col, belly_color.rgb, cream * glow_mask * spots * smoothstep(.16, .37, a));
		}
		vec2 f = p * vec2(4.0, .64 / max(.5, COLOR.a)) * density;
		f.x += 3.6 * mottling;
		float lock = noise(f * vec2(.21, .5)) - .5;
		float hair = noise(f + 2.2 * lock) - .5;
		if (fine) hair = hair * .64 + .36 * (noise(f * 2.62) - .5);
		float grain = (.47 * hair + .22 * lock) * detail;
		col *= .74 + .18*mottling + grain;
		col += (.045 + col * .18) * fres;
		n = normalize(vec3(grain * .52, lock * detail * .055, 1.0));
		if (glow > 0.0) {
			float seam = abs(noise(p*vec2(24.0, 11.0) + .5*mottling) - .5);
			glow_mask *= (1.0 - smoothstep(.013, .113, seam)) * (.56 + .4*mottling);
		}
	} else if (mode == 1) {
		vec2 g = p * vec2(density * 1.45, density);
		vec2 cell = fract(g + vec2(floor(g.y)*.5, 0.0)) - .5;
		float scale = 1.0 - smoothstep(.2, .54, length(cell));
		n = normalize(vec3(cell * (1.0 - scale) * .59 * detail, 1.0));
		float sp = smoothstep(.095, .29, mottling + .11 * (scale-.5));
		col = mix(col, mark_color.rgb, sp * spots * .65);
		glow_mask *= sp;
		col *= .76 + .14 * (scale - .5) * detail;
		rough = .39;
		spec = .51;
	} else if (mode == 2) {
		float pits = noise(p * density * 2.0) - .5;
		n = normalize(vec3(pits * .16 * detail, .0, 1.0));
		vec3 film = .5 + .5 * cos(6.2831 * (fres*.9 + .2*mottling + vec3(0.0,.33,.67)));
		col *= (1.0 - .66 * film * (1.0-belly)) * (.92 + pits * .16 * detail);
		col += vec3(.32,.23,.06) * fres * (1.0-belly);
		rough = .25;
		spec = .62;
		metal = .34;
	} else {
		// Tiny wet pores and broken islands of colour, without reptile scales.
		float pores = noise(p * 95.0) - .5;
		float spot = smoothstep(.13, .22, mottling + .08 * pores);
		col = mix(col, mark_color.rgb, spot * .74 * (1.0 - belly));
		col *= .82 + .25*mottling;
		n = normalize(vec3(pores*.18*detail, mottling*.07, 1.0));
		glow_mask *= spot;
		spec = .53;
		rough = .3;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL_MAP = n*.5+.5;
	float pulse = still ? .86 : .82 + .18*sin(TIME*2.3 + UV.y*9.0);
	EMISSION = glow_color.rgb * glow_mask * glow * pulse;
}
