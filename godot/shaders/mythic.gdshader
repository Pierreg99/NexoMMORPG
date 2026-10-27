shader_type spatial;
render_mode cull_disabled;
// Mythic creatures (mythic.gd): the part colours come in as vertex colours; the mode adds the surface.
//   0 stone: mottled weathering, dark cracks, pale lichen on upward faces
//   1 scales: overlapping cells along the loft UVs, darker seams, a paler belly
//   2 skin and cloth: smooth with a soft sheen; two_tone gives back faces their own colour (cape lining)
//   3 fur: fine streaks along the loft, a paler belly
uniform int mode = 0;
uniform vec4 belly_color : source_color = vec4(.8, .75, .6, 1.0);
uniform float belly = 0.0;
uniform vec4 inner_color : source_color = vec4(.4, .05, .08, 1.0);
uniform bool two_tone = false;
uniform float sheen = 0.0;
// Realm variants: the part colours shift toward `recolor` (keeping their light and dark), cracks glow
// (demons, the infernal hydra) and a ghostly rim lights the wraith.
uniform vec4 recolor : source_color = vec4(1.0);
uniform float recolor_amount = 0.0;
// Raises dark parts toward the new colour (white and gold robes over a black coat).
uniform float recolor_lift = 0.0;
uniform float veins = 0.0;
uniform vec4 vein_glow : source_color = vec4(1.0, .4, .1, 1.0);
uniform float ghost = 0.0;
uniform vec4 ghost_color : source_color = vec4(.35, .95, .85, 1.0);

varying vec3 local_pos;
varying vec3 local_normal;

float hash(vec3 p) {
	p = fract(p * .3183099 + .1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	// Part colours are authored in sRGB.
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	if (recolor_amount > 0.0) base = mix(base, recolor.rgb * max(dot(base, vec3(.2126, .7152, .0722)) * 2.8, recolor_lift), recolor_amount);
	float n = noise(local_pos * 7.0) * .55 + noise(local_pos * 19.0) * .3 + noise(local_pos * 47.0) * .15;
	float rough = .8;
	float spec = .4;
	if (mode == 0) {
		float crack = 1.0 - smoothstep(.0, .045, abs(noise(local_pos * 5.5) - .5));
		float lichen = smoothstep(.55, .9, local_normal.y) * smoothstep(.55, .75, noise(local_pos * 3.0));
		base *= .72 + .5 * n;
		base = mix(base, base * .35, crack * .8);
		base = mix(base, vec3(.62, .66, .5), lichen * .45);
		rough = .96;
		spec = .2;
	} else if (mode == 1) {
		vec2 grid = UV * vec2(16.0, 26.0);
		grid.x += floor(grid.y) * .5;
		vec2 cell = fract(grid) - vec2(.5, .3);
		float scale_shape = smoothstep(.62, .18, length(cell * vec2(1.0, 1.4)));
		base *= .74 + .32 * scale_shape + .14 * n;
		rough = .42 + .3 * (1.0 - scale_shape);
		spec = .55;
	} else if (mode == 2) {
		base *= .9 + .18 * n;
		rough = .58 - .25 * sheen;
		spec = .5;
	} else {
		float streak = noise(vec3(UV.x * 60.0, UV.y * 5.0, local_pos.y * 4.0));
		base *= .7 + .4 * streak + .12 * n;
		rough = .92;
		spec = .25;
	}
	if (belly > 0.0) base = mix(base, belly_color.rgb * (.85 + .25 * n), belly * smoothstep(-.05, -.55, local_normal.y));
	if (two_tone && !FRONT_FACING) base = inner_color.rgb * (.85 + .2 * n);
	ALBEDO = base;
	if (veins > 0.0) {
		float vein = 1.0 - smoothstep(.0, .03, abs(noise(local_pos * 4.5 + 3.0) - .5));
		EMISSION = vein_glow.rgb * vein * veins * 2.5;
	}
	if (ghost > 0.0) EMISSION += ghost_color.rgb * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5) * ghost * 1.6;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
