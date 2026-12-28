#ifdef COASTAL_DEPTH
uniform sampler2D ripple_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
#endif

#ifdef WATER_REFLECTION
uniform sampler2D opaque_scene : hint_screen_texture, filter_linear, repeat_disable;

// Start with the reflected ray at infinity, then correct for the nearest
// opaque depth twice. Fade the sample wherever the ray leaves the view or
// meets geometry in front of the reflecting surface.
vec4 reflected_scene(vec3 start, vec3 ray, mat4 proj, mat4 inv_proj) {
	if (ray.z >= -0.02) return vec4(0.0);
	vec2 focal = vec2(proj[0][0], proj[1][1]) * 0.5;
	vec2 uv = vec2(0.5) - ray.xy * focal / ray.z;
	float confidence = 1.0;
	for (int step_index = 0; step_index < 2; step_index++) {
		float depth = textureLod(scene_depth, uv, 0.0).r;
		vec4 hit = inv_proj * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
		float z = hit.z / max(hit.w, 0.00001);
		confidence *= smoothstep(0.05, 0.45, start.z - z);
		vec3 point = start + ray * ((z - start.z) / ray.z);
		uv = vec2(0.5) - point.xy * focal / z;
	}
	vec2 edge = min(uv, vec2(1.0) - uv);
	confidence *= smoothstep(0.0, 0.07, min(edge.x, edge.y));
	return vec4(textureLod(opaque_scene, uv, 0.0).rgb, confidence);
}
#endif

uniform vec4 tint : source_color = vec4(0.035, 0.24, 0.29, 0.82);
uniform bool lava = false;
uniform bool motion_enabled = true;
uniform float animation_seconds = 0.0;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.7;
uniform float hyperreal_water : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun_direction = vec3(0.45, 0.58, 0.68);
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform vec3 sky_horizon_color : source_color = vec3(0.68, 0.80, 0.90);
uniform sampler2D crust_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crust_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// On the continent each territory keeps its own sea or lava: one texel per tile, white where this sheet
// belongs; mask_rect is the covered area (x, z of the corner, width, depth in metres).
uniform bool masked = false;
uniform sampler2D territory_mask : filter_nearest, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
varying vec2 surface_position;

void vertex() {
	float t = motion_enabled ? animation_seconds : 0.0;
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += sin(p.x * 0.45 + t) * 0.06 + cos(p.y * 0.32 + t * 0.7) * 0.04;
	surface_position = p;
}

void fragment() {
	float t = motion_enabled ? animation_seconds : 0.0;
	vec2 p = surface_position;
	if (masked && texture(territory_mask, clamp((p - mask_rect.xy) / mask_rect.zw, vec2(0.001), vec2(0.999))).r < 0.5) {
		discard;
	}
	if (lava) {
		// Slowly flowing fissures reveal a dark, rough crust instead of a flat orange sheet.
		vec3 crust = texture(crust_albedo, p * 0.55).rgb;
		float grain = dot(crust, vec3(0.333));
		float cells = abs(sin(p.x * 0.9 + sin(p.y * 0.8 + t * 0.12) + sin(p.y * 4.2) * 0.12) * cos(p.y * 0.72 - sin(p.x * 0.63)));
		float hot = 1.0 - smoothstep(0.035 + grain * 0.025, 0.14 + grain * 0.04, cells);
		vec3 molten = mix(tint.rgb, vec3(1.0, 0.64, 0.12), 1.0 - smoothstep(0.0, 0.045, cells));
		ALBEDO = mix(crust * 0.38, molten * 0.36, hot);
		EMISSION = molten * hot * 0.7;
		NORMAL_MAP = texture(crust_normal, p * 0.55).rgb;
		NORMAL_MAP_DEPTH = 0.85 * (1.0 - hot);
		ROUGHNESS = mix(0.92, 0.45, hot);
		ALPHA = 1.0;
	} else {
		float distance_fade = 1.0 / (1.0 + length(VERTEX) * 0.018);
#ifdef COASTAL_DEPTH
		// Capillary ripples ride over slower, broader swells. Use different
		// advective speeds, with both layers anchored in world space.
		mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec3 swell = texture(ripple_map, p / 17.0 - vec2(0.052, 0.016) * t).rgb - 0.5;
		vec3 chop = texture(ripple_map, turn * p / 4.7 - vec2(0.11, 0.025) * t + swell.rg * 0.08).rgb - 0.5;
		vec2 slope = (swell.xy * 0.42 + chop.xy * turn * 0.55) * ripple_strength * distance_fade;
		if (hyperreal_water > 0.01) {
			vec3 capillary = texture(ripple_map, (turn * p) / 1.85 + vec2(0.09, -0.14) * t).rgb - 0.5;
			slope += (capillary.xy * 0.28) * hyperreal_water * ripple_strength * distance_fade;
		}
#else
		float wave_a = dot(p, vec2(0.85, 0.35)) * 2.0 + t * 0.9 + sin(p.y * 0.2) * 0.8;
		float wave_b = dot(p, vec2(-0.28, 0.96)) * 3.5 - t * 1.2 + sin(p.x * 0.15) * 1.1;
		float wave_c = dot(p, vec2(0.56, 0.82)) * 6.8 + t * 1.7;
		float ripples = sin(wave_a) * 0.65 + sin(wave_b) * 0.35;
		vec2 slope = (cos(wave_a) * vec2(0.85, 0.35) * 0.18 + cos(wave_b) * vec2(-0.28, 0.96) * 0.09 + cos(wave_c) * vec2(0.56, 0.82) * 0.035) * ripple_strength * distance_fade;
#endif
		float incidence = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
		vec3 wave_normal = normalize(mat3(VIEW_MATRIX) * vec3(slope.x, 1.0, -slope.y));
		NORMAL = FRONT_FACING ? wave_normal : -wave_normal;
		float fresnel = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
#ifdef COASTAL_DEPTH
		// In Compatibility the depth buffer maps to [-1,1] NDC, including reverse Z.
		float depth = texture(scene_depth, SCREEN_UV).r;
		vec4 floor_view = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
		float path = max(0.0, VERTEX.z - floor_view.z / max(floor_view.w, 0.00001)) / max(VIEW.z, 0.01);
		float shallow = exp(-path * 0.42);
		// The path through water controls light absorption, but the depth
		// perpendicular to the surface controls where the foam breaks.
		float column = path * incidence;
		// Coastline triangles are metres across. Let each small wave run up
		// the wet sand independently and thin to a film at its leading edge.
		float wash = max(0.0, column - 0.034 + 0.092 * swell.z + 0.058 * chop.z);
		float fringe = max(0.02, 0.082 + 0.14 * swell.z + 0.095 * chop.z);
		float foam = 1.0 - smoothstep(fringe * 0.35, fringe, wash);
		float lace = texture(ripple_map, p * 0.81 + chop.rg * 0.12 - vec2(t * 0.08)).b - 0.5;
		foam *= smoothstep(-0.3, 0.31, lace + 0.7 * chop.z + 0.45 * swell.z);
		foam *= (1.0 - smoothstep(25.0, 95.0, length(VERTEX)));
		vec3 deep = tint.rgb * vec3(0.30, 0.42, 0.58);
		vec3 lagoon = tint.rgb * vec3(1.42, 1.28, 1.16);
		vec3 beer = exp(-column * vec3(0.46, 0.19, 0.11));
		vec3 base_water = mix(deep, lagoon, exp(-column * 0.65));
		ALBEDO = mix(base_water, mix(deep, lagoon * beer, 0.72), hyperreal_water);
		ALBEDO = mix(ALBEDO, vec3(0.45, 0.52, 0.49), foam);
#ifdef WATER_REFLECTION
		vec4 reflection = reflected_scene(VERTEX, reflect(-VIEW, NORMAL), PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		float reflectivity = reflection.a * clamp(fresnel * 0.92, 0.0, 0.87) * (1.0 - foam);
		ALBEDO *= 1.0 - reflectivity;
		vec3 sky_fallback = sky_horizon_color * fresnel * (1.0 - reflection.a) * (1.0 - foam) * 0.45 * hyperreal_water;
		vec3 sun_view = normalize((VIEW_MATRIX * vec4(normalize(sun_direction), 0.0)).xyz);
		float glint = pow(max(dot(reflect(-sun_view, NORMAL), VIEW), 0.0), 180.0) * (1.0 - foam) * hyperreal_water;
		EMISSION = reflection.rgb * reflectivity * 0.82 + sky_fallback + sun_color * glint * 1.15;
#endif
		ROUGHNESS = 0.21 + (1.0 - distance_fade) * 0.10 + foam * 0.39;
		ALPHA = clamp(mix(tint.a + 0.12, 0.09, shallow) + fresnel * 0.31 + foam * 0.76, 0.0, 1.0);
		ALPHA *= smoothstep(0.0, 0.034, wash);
#else
		ALBEDO = mix(tint.rgb * (0.82 + ripples * 0.09), vec3(0.25, 0.47, 0.51), fresnel * 0.42);
		ROUGHNESS = 0.34 + (1.0 - distance_fade) * 0.15 + ripples * 0.025;
		ALPHA = clamp(tint.a + fresnel * 0.12, 0.0, 1.0);
#endif
	}
	METALLIC = 0.0;
#ifdef WATER_REFLECTION
	SPECULAR = 0.15;
#else
	SPECULAR = lava ? 0.35 : 0.32;
#endif
}
