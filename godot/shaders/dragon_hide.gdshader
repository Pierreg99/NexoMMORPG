shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Dragon hide on lofted UVs. Tiled scale normals with darker crevices and mottling, belly plates with
// transverse grooves, the mouth interior, and ember light in the seams that rises with `ember`.
// Vertex colour: R belly, G seam glow mask, B mouth interior.

uniform vec4 hide_color : source_color = vec4(.1, .08, .08, 1.0);
uniform vec4 belly_color : source_color = vec4(.3, .22, .18, 1.0);
uniform vec4 mouth_color : source_color = vec4(.3, .04, .05, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, .4, .1, 1.0);
uniform sampler2D scale_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scale_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float ember = .2;
uniform float sheen = .3;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float belly = COLOR.r;
	float seam = COLOR.g;
	float mouth = COLOR.b;
	vec3 scales = texture(scale_normal, UV).rgb;
	// Belly plates: wide transverse bands with a groove between them.
	float plate = fract(UV.y * 1.6);
	float slope = plate < .12 ? plate / .12 - 1.0 : (plate > .86 ? (plate - .86) / .14 : 0.0);
	vec3 plates = vec3(.5, .5 + slope * .38, 1.0);
	vec3 nm = mix(scales, plates, smoothstep(.35, .8, belly));
	nm = mix(nm, vec3(.5, .5, 1.0), mouth * .8);
	vec3 d = nm * 2.0 - 1.0;
	float crevice = clamp(length(d.xy) * 1.9, 0.0, 1.0);
	float seams = clamp(length(scales.xy * 2.0 - 1.0) * 1.9, 0.0, 1.0) * (1.0 - smoothstep(.35, .8, belly));
	float mottle = noise(UV * vec2(2.0, .9)) * .55 + noise(UV * vec2(7.0, 3.5)) * .45;
	vec3 base = mix(hide_color.rgb, belly_color.rgb, belly) * mix(.85, 1.45, mottle);
	base *= mix(1.0, .42, crevice * (1.0 - belly * .4));
	ALBEDO = mix(base, mouth_color.rgb, mouth);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(texture(scale_rough, UV).r * .5 + .28, .3, mouth);
	SPECULAR = .45;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// The throat only kindles when the breath charges (ember above ~.6).
	// Magma shows through in patches rather than along every scale.
	float cracks = smoothstep(.5, .78, noise(UV * vec2(1.3, .55) + vec2(3.1, 0.0)));
	vec3 glow = ember_color.rgb * (seam * cracks * pow(seams, 2.5) * (.06 + ember * 1.2) + mouth * smoothstep(.6, 1.6, ember) * .8);
	EMISSION = glow + mix(hide_color.rgb, ember_color.rgb, .25) * fres * sheen;
}
