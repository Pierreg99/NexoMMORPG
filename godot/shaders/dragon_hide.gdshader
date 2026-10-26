shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Dragon hide on lofted UVs (u around the girth, v along the body, both in girth-relative units).
// Procedural overlapping scales on a staggered lattice, where the scale nearer the head lies over the
// one behind it. Large keeled scutes run along the spine, and the belly has transverse plates. Each
// scale has its own tone and roughness, crevices are dark, and the mouth interior is wet. Ember light
// in the crevices rises with `ember`. Vertex colour: R belly, G seam glow mask, B mouth interior,
// A dorsal ridge. With `procedural` off (Performance profile) the tiled scale texture is used instead.

uniform vec4 hide_color : source_color = vec4(.1, .08, .08, 1.0);
uniform vec4 belly_color : source_color = vec4(.3, .22, .18, 1.0);
uniform vec4 mouth_color : source_color = vec4(.3, .04, .05, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, .4, .1, 1.0);
uniform sampler2D scale_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scale_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool procedural = true;
uniform float density = 13.0;
uniform float ember = .2;
uniform float sheen = .2;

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

// Height 1 at a scale's crown and 0 at its rim, its gradient in lattice space, and a per-scale hash.
float scales(vec2 p, vec2 radius, float keel, out vec2 grad, out float id) {
	float best = -1e9;
	float height = 0.0;
	grad = vec2(0.0);
	id = 0.0;
	float row0 = floor(p.y);
	for (int dr = -1; dr <= 1; dr++) {
		float row = row0 + float(dr);
		float shift = mod(row, 2.0) * .5;
		float col0 = floor(p.x - shift);
		for (int dc = -1; dc <= 1; dc++) {
			float col = col0 + float(dc);
			float seed = hash12(vec2(col, row));
			// The free edge of each scale reaches back toward the tail.
			vec2 e = p - vec2(col + shift + .5 + (seed - .5) * .14, row + .5) + vec2(0.0, .22);
			vec2 q = e / radius;
			float h = 1.0 - dot(q, q);
			if (h <= 0.0) continue;
			float ridge = keel * exp(-q.x * q.x * 30.0) * clamp(.6 - q.y, 0.0, 1.0);
			float priority = row * 4.0 + h;
			if (priority > best) {
				best = priority;
				height = h + ridge;
				grad = -2.0 * e / (radius * radius) + vec2(-60.0 * q.x / radius.x * ridge, 0.0);
				id = seed;
			}
		}
	}
	return height;
}

void fragment() {
	float belly = COLOR.r;
	float seam = COLOR.g;
	float mouth = COLOR.b;
	float dorsal = COLOR.a;
	float mottle = noise(UV * vec2(2.0, .9)) * .55 + noise(UV * vec2(7.0, 3.5)) * .45;
	vec3 n;
	float crevice;
	float tone = .5;
	float crown = .5;
	if (procedural) {
		vec2 grad;
		float id;
		float h = scales(UV * density, vec2(.6, .76), .12, grad, id);
		vec2 slope = grad * density;
		// Larger keeled scutes along the spine, with a ragged boundary.
		vec2 grad2;
		float id2;
		vec2 scute_scale = vec2(.5, .42);
		float h2 = scales(UV * density * scute_scale + vec2(.25, 0.0), vec2(.56, .7), .45, grad2, id2);
		float scute = step(.5, dorsal + (id2 - .5) * .3);
		h = mix(h, h2, scute);
		slope = mix(slope, grad2 * density * scute_scale, scute);
		id = mix(id, id2, scute);
		// Belly plates: wide transverse bands with a groove between them.
		float rows = UV.y * density * .16;
		float plate = fract(rows);
		float groove = plate < .1 ? plate / .1 - 1.0 : (plate > .88 ? (plate - .88) / .12 : 0.0);
		float plated = smoothstep(.35, .8, belly);
		h = mix(h, 1.0 - abs(groove), plated);
		slope = mix(slope, vec2(0.0, groove * 6.0), plated);
		id = mix(id, hash12(vec2(floor(rows), 1.7)), plated);
		n = normalize(vec3(-slope * .022, 1.0));
		crevice = 1.0 - smoothstep(0.0, .3, h);
		tone = id;
		crown = h;
	} else {
		vec3 tex = texture(scale_normal, UV).rgb;
		n = normalize(tex * 2.0 - 1.0);
		crevice = clamp(length(n.xy) * 1.9, 0.0, 1.0);
	}
	n = normalize(mix(n, vec3(0.0, 0.0, 1.0), mouth));
	vec3 base = mix(hide_color.rgb, belly_color.rgb, belly) * mix(.85, 1.4, mottle) * (.78 + .44 * tone) * mix(.9, 1.12, crown);
	base *= mix(1.0, .32, crevice * (1.0 - mouth));
	ALBEDO = mix(base, mouth_color.rgb, mouth);
	NORMAL_MAP = n * .5 + .5;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(mix(.44, .7, tone) + crevice * .2, .2, mouth);
	SPECULAR = .36;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// Magma shows through in patches rather than along every scale; the throat kindles when breath charges.
	float cracks = smoothstep(.5, .78, noise(UV * vec2(1.3, .55) + vec2(3.1, 0.0)));
	vec3 glow = ember_color.rgb * (seam * cracks * pow(crevice, 2.0) * (.06 + ember * 1.2) + mouth * smoothstep(.6, 1.6, ember) * .8);
	EMISSION = glow + mix(hide_color.rgb, ember_color.rgb, .25) * fres * sheen;
}
