shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Hover car paint for GL Compatibility. Paint mode: metallic base under a clearcoat with a fresnel sheen
// and a soft horizon reflection, sub-pixel-safe metal flakes, a two-tone accent (vertex color R), racing
// stripes and panel lines at model-space seams (both masked to the lofted body by vertex color G; vertex
// color B is baked occlusion). Emissive mode lights strips by channel (vertex alpha: 0 side, .25 head,
// .5 tail, .75 thrust core, 1 display) with a travelling pulse; `motion` = 0 freezes every animation.

uniform bool emissive = false;
uniform vec4 paint : source_color = vec4(0.85, 0.9, 0.94, 1.0);
uniform vec4 accent : source_color = vec4(0.31, 0.95, 1.0, 1.0);
uniform vec4 sheen : source_color = vec4(0.72, 0.84, 1.0, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.72;
uniform float roughness_amount : hint_range(0.0, 1.0) = 0.32;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.85;
uniform float flake_scale = 260.0;
uniform float flake_strength : hint_range(0.0, 1.0) = 0.22;
uniform float stripe_width = 0.0;
uniform float stripe_gap = 0.035;
uniform vec4 seams_z = vec4(99.0);
uniform float seam_u = 99.0;
uniform vec2 seam_u_range = vec2(-99.0, 99.0);
uniform float seam_width = 0.007;
uniform float motion : hint_range(0.0, 1.0) = 1.0;
uniform float energy = 1.0;
uniform float head_energy = 1.0;
uniform float tail_energy = 0.7;
uniform float thrust = 0.2;
uniform float pulse_speed = 2.4;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Anti-aliased line of `width` metres centred on d = 0.
float line_mask(float d, float width) {
	float aa = fwidth(d) + 0.00001;
	return 1.0 - smoothstep(width * 0.5, width * 0.5 + aa, abs(d));
}

void fragment() {
	if (emissive) {
		int channel = int(round(COLOR.a * 4.0));
		vec3 tint = pow(COLOR.rgb, vec3(2.2));
		float t = TIME * motion;
		float level = 1.0;
		if (channel == 0) {
			float wave = 0.5 + 0.5 * sin(t * pulse_speed - local_pos.z * 1.8);
			level = mix(1.0, 0.55 + 0.75 * wave, motion);
		} else if (channel == 1) {
			level = head_energy;
		} else if (channel == 2) {
			level = tail_energy;
		} else if (channel == 3) {
			level = 0.35 + thrust * 2.2 + 0.08 * sin(t * 37.0) * motion;
		} else {
			level = 0.8 + 0.12 * sin(t * 3.0 + local_pos.x * 20.0) * motion;
		}
		ALBEDO = tint * 0.08;
		METALLIC = 0.0;
		ROUGHNESS = 0.3;
		EMISSION = tint * level * energy * 2.6;
	} else {
		float body = COLOR.g;
		vec3 base = mix(paint.rgb, accent.rgb, COLOR.r);
		// Twin racing stripes either side of the centre line; UV.x is arc length from the top centre.
		if (stripe_width > 0.0) {
			float band = line_mask(abs(UV.x) - (stripe_gap + stripe_width * 0.5), stripe_width);
			base = mix(base, accent.rgb, band * body);
		}
		// Panel lines: transverse cuts at model-space z and a shoulder line at constant arc length.
		float seam = line_mask(local_pos.z - seams_z.x, seam_width);
		seam = max(seam, line_mask(local_pos.z - seams_z.y, seam_width));
		seam = max(seam, line_mask(local_pos.z - seams_z.z, seam_width));
		seam = max(seam, line_mask(local_pos.z - seams_z.w, seam_width));
		float inside = step(seam_u_range.x, local_pos.z) * step(local_pos.z, seam_u_range.y);
		seam = max(seam, line_mask(abs(UV.x) - seam_u, seam_width) * inside) * body;
		// Flakes: one random facet per cell, faded out before the cells shrink below a pixel.
		vec2 cell = floor(UV * flake_scale);
		float fade = 1.0 - smoothstep(0.35, 0.9, fwidth(UV.x * flake_scale) + fwidth(UV.y * flake_scale));
		vec3 flake = vec3(hash(cell), hash(cell + 17.31), hash(cell + 41.7)) * 2.0 - 1.0;
		vec3 n = normalize(NORMAL + flake * flake_strength * fade * (1.0 - seam));
		NORMAL = n;
		float facing = clamp(dot(n, VIEW), 0.0, 1.0);
		float fresnel = pow(1.0 - facing, 5.0);
		vec3 reflected = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		float horizon = smoothstep(-0.04, 0.08, reflected.y);
		vec3 environment = mix(vec3(0.04, 0.045, 0.05), sheen.rgb, horizon);
		ALBEDO = max(base * (1.0 - seam * 0.72) + flake.x * 0.025 * fade, vec3(0.0));
		METALLIC = metallic_amount * (1.0 - seam * 0.5);
		ROUGHNESS = mix(roughness_amount, 0.75, seam);
		CLEARCOAT = clearcoat_amount * (1.0 - seam);
		CLEARCOAT_ROUGHNESS = 0.08;
		AO = COLOR.b;
		EMISSION = environment * (0.03 + 0.22 * fresnel) * clearcoat_amount * (1.0 - seam);
	}
}
