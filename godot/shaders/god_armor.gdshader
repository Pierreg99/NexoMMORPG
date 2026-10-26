shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Plate armor for the Hypergods and the Nexus Wardens. Polished metal with a hammered micro-relief
// and the metal_plate normal map, engraved filigree with a gold inlay that faintly glows in the
// bearer's colour, darker patina in and around the grooves, worn bright edges at grazing angles,
// and a slow tone variation across the plates. UV: lofted coordinates (u around, v along).

uniform vec4 metal_color : source_color = vec4(.75, .6, .3, 1.0);
uniform vec4 inlay_color : source_color = vec4(.9, .72, .35, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, .8, .4, 1.0);
uniform sampler2D plate_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plate_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float roughness = .3;
uniform float engraving = 1.0;
uniform float glow = .25;
uniform float grime = .4;
uniform vec2 uv_scale = vec2(1.0, 1.0);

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

// Distance-like field of the ornament: interlaced wavy lines and spiral rosettes in panels.
float ornament(vec2 uv) {
	float a = abs(sin(uv.x * 9.0 + sin(uv.y * 7.0) * 1.8));
	float b = abs(sin(uv.y * 9.0 + sin(uv.x * 6.0 + 1.3) * 1.8));
	vec2 cell = fract(uv * 1.5) - .5;
	float rosette = abs(sin(length(cell) * 30.0 + atan(cell.y, cell.x) * 2.0));
	// Only some plates carry ornament; the rest stay plain polished steel.
	float panel = step(.55, noise(floor(uv * 1.5) + .37));
	float border = abs(fract(uv.y * .75) - .5) * 2.0;
	border = abs(border - .92) * 6.0;
	return mix(min(1.0, border), min(min(min(a, b), rosette), border), panel);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	float field = ornament(uv);
	float line = (1.0 - smoothstep(.04, .1, field)) * engraving;
	float halo = (1.0 - smoothstep(.1, .3, field)) * engraving;
	// Groove relief from the ornament's slope (finite differences in UV).
	float e = .004;
	float fx = ornament(uv + vec2(e, 0.0)) - field;
	float fy = ornament(uv + vec2(0.0, e)) - field;
	vec3 groove = normalize(vec3(-fx / e * .012 * engraving, -fy / e * .012 * engraving, 1.0));
	vec3 plate = texture(plate_normal, uv * 1.6).rgb * 2.0 - 1.0;
	vec3 hammer = vec3(noise(uv * 46.0) - .5, noise(uv * 46.0 + 9.1) - .5, 6.0);
	vec3 n = normalize(vec3(plate.xy * .08 + groove.xy + hammer.xy * .1, 1.0));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	vec3 base = metal_color.rgb * (.82 + .32 * noise(uv * 2.5));
	base = mix(base, base * .38, halo * grime * (1.0 - line));
	ALBEDO = mix(base, inlay_color.rgb, line);
	METALLIC = 1.0;
	float rough = roughness + texture(plate_rough, uv * 1.6).r * .18 + halo * grime * .25 - line * .08 - edge * .12;
	ROUGHNESS = clamp(rough, .06, 1.0);
	NORMAL_MAP = n * .5 + .5;
	EMISSION = glow_color.rgb * line * glow;
}
