shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Region ground for the streamed heightfield (terrain_stream.gd). Textures are projected from world
// position, so patches of any size line up.
// - Close up, the ground texture is blended with a rotated copy and a larger-scale sample further out,
//   so it never tiles visibly across a kilometre-wide view.
// - Steep slopes show rock, projected along the dominant axis (triplanar) at two scales.
// - Erosion masks from the vertex colour: R flow darkens and greens gullies and stream beds, G sediment
//   lightens fans and valley floors.
// - Height bands: wet shoreline, sand beaches, and snow above the snow line on all but the steepest faces.
// - Distant ground loses normal detail and picks up the region's macro tint, as aerial views do.
// - On the continent a patch may lie across two territories: vertex colour B is the neighbour's share,
//   drawn with its own ground texture and palette (the *_b uniforms), so each territory keeps its look
//   and the two meet in a soft band.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool detail_enabled = true;
uniform bool meadow = false;
uniform bool cliff = false;
uniform sampler2D sward_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sward_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float roughness_bias : hint_range(-0.3, 0.3) = 0.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
uniform vec4 rock_tint : source_color = vec4(0.82, 0.8, 0.78, 1.0);
uniform float slope_start = 0.16;
uniform float slope_end = 0.34;
uniform vec4 ground_tint : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wet_level = -100.0;
uniform vec4 flow_tint : source_color = vec4(0.42, 0.5, 0.32, 1.0);
uniform vec4 sediment_tint : source_color = vec4(0.78, 0.72, 0.6, 1.0);
uniform vec4 shore_tint : source_color = vec4(0.86, 0.79, 0.62, 1.0);
uniform float shore_band = 0.0;
uniform float snow_line = 100000.0;
uniform vec4 snow_tint : source_color = vec4(0.93, 0.95, 0.98, 1.0);
uniform vec4 far_tint : source_color = vec4(0.5, 0.55, 0.45, 1.0);
uniform float albedo_scale = 1.0;
uniform sampler2D albedo_map_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ground_tint_b : source_color = vec4(1.0);
uniform float tint_amount_b = 0.0;
uniform vec4 rock_tint_b : source_color = vec4(0.82, 0.8, 0.78, 1.0);
uniform float slope_start_b = 0.16;
uniform float slope_end_b = 0.34;
uniform float wet_level_b = -100.0;
uniform vec4 flow_tint_b : source_color = vec4(0.42, 0.5, 0.32, 1.0);
uniform vec4 sediment_tint_b : source_color = vec4(0.78, 0.72, 0.6, 1.0);
uniform vec4 shore_tint_b : source_color = vec4(0.86, 0.79, 0.62, 1.0);
uniform float shore_band_b = 0.0;
uniform float snow_line_b = 100000.0;
uniform vec4 far_tint_b : source_color = vec4(0.5, 0.55, 0.45, 1.0);
uniform float albedo_scale_b = 1.0;
uniform float hyperreal_detail : hint_range(0.0, 1.0) = 0.0;
uniform float rain_wetness : hint_range(0.0, 1.0) = 0.0;
uniform float micro_detail_strength : hint_range(0.0, 1.5) = 0.55;
varying vec3 world_position;
varying vec3 world_normal;
varying vec4 masks;

float macro_noise(vec2 p) {
	return sin(p.x * 0.031 + sin(p.y * 0.023) * 2.0) * 0.5 + sin(p.y * 0.047 - p.x * 0.017) * 0.35 + sin((p.x + p.y) * 0.083) * 0.15;
}

float large_noise(vec2 p) {
	return sin(p.x * 0.0041 + sin(p.y * 0.0033) * 2.3) * 0.5 + sin(p.y * 0.0057 - p.x * 0.0029) * 0.35 + sin((p.x - p.y) * 0.011) * 0.15;
}

// The neighbouring territory's ground on its share of a border patch (no rotated detail layer).
vec3 neighbour_ground(vec2 uv, float far_mix, float macro, float large, float flow, float sediment, float slope, vec3 rock_sample, float y, float variation) {
	vec3 c = texture(albedo_map_b, uv).rgb;
	vec3 broad = texture(albedo_map_b, uv * 0.163 + vec2(0.21, 0.47)).rgb;
	c = mix(c, mix(c, broad, 0.6), far_mix);
	c = mix(c, c * ground_tint_b.rgb * 1.7, tint_amount_b * smoothstep(-0.35, 0.55, macro * 0.6 + large * 0.6));
	c = mix(c, c * flow_tint_b.rgb * 1.6, flow * 0.55);
	c = mix(c, mix(c, sediment_tint_b.rgb, 0.55), sediment * 0.6);
	float rock = smoothstep(slope_start_b, slope_end_b, slope + macro * 0.05 - flow * 0.04);
	c = mix(c, rock_sample * rock_tint_b.rgb * (0.92 + large * 0.1), rock);
	float shore = shore_band_b > 0.0 ? 1.0 - smoothstep(wet_level_b + shore_band_b * 0.6, wet_level_b + shore_band_b, y + macro * 0.4) : 0.0;
	c = mix(c, shore_tint_b.rgb * (0.48 + 0.36 * dot(broad, vec3(0.3, 0.5, 0.2)) + macro * 0.09), shore * (1.0 - rock) * 0.85);
	c *= 1.0 - (1.0 - smoothstep(wet_level_b, wet_level_b + 0.9, y)) * 0.32;
	float snow_edge = snow_line_b + large * 40.0 + macro * 6.0;
	float snow = smoothstep(snow_edge, snow_edge + 25.0, y) * (1.0 - smoothstep(0.22, 0.42, slope));
	c = mix(c, snow_tint.rgb * (0.8 + macro * 0.1 + large * 0.06), snow);
	c = mix(c, far_tint_b.rgb * (0.85 + large * 0.15) * (1.0 - rock * 0.2) + snow * 0.35, far_mix * (0.33 - rock * 0.27) * (1.0 - snow));
	return c * (0.94 + variation * 0.06 * (1.0 - far_mix) + macro * 0.05) * albedo_scale_b;
}

// Triplanar gradients are in the same frame as the projected colour. The
// metres-per-tile scale changes with distance, never with the patch origin.
void stone(vec3 p, vec3 w, out vec3 base, out vec3 relief) {
	vec2 x = texture(rock_normal, p.zy).rg * 2.0 - 1.0;
	vec2 y = texture(rock_normal, p.xz).rg * 2.0 - 1.0;
	vec2 z = texture(rock_normal, p.xy).rg * 2.0 - 1.0;
	relief = vec3(0.0, -x.y, x.x) * w.x + vec3(y.x, 0.0, -y.y) * w.y + vec3(z.x, -z.y, 0.0) * w.z;
	base = texture(rock_albedo, p.zy).rgb * w.x + texture(rock_albedo, p.xz).rgb * w.y + texture(rock_albedo, p.xy).rgb * w.z;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	masks = COLOR;
}

void fragment() {
	vec2 ground_position = world_position.xz;
	vec2 uv = ground_position / 6.0;
	float distance_to_eye = length(VERTEX);
	float far_mix = smoothstep(60.0, 420.0, distance_to_eye);
	vec3 surface_color = texture(albedo_map, uv).rgb;
	vec3 surface_normal = texture(normal_map, uv).rgb * 2.0 - 1.0;
	float surface_roughness = texture(roughness_map, uv).r;
	if (detail_enabled) {
		// Blend complete PBR samples, including the rotated tangent-space normal.
		vec2 rotated_uv = vec2(-uv.y, uv.x) + vec2(0.37, 0.19);
		float blend = smoothstep(-0.65, 0.65, sin(ground_position.x * 0.11) * cos(ground_position.y * 0.09));
		surface_color = mix(surface_color, texture(albedo_map, rotated_uv).rgb, blend * 0.7);
		vec3 second_normal = texture(normal_map, rotated_uv).rgb * 2.0 - 1.0;
		second_normal.xy = vec2(second_normal.y, -second_normal.x);
		surface_normal = normalize(mix(surface_normal, second_normal, blend * 0.7));
		surface_roughness = mix(surface_roughness, texture(roughness_map, rotated_uv).r, blend * 0.7);
	}
	// Further out the same texture at six times the scale hides the repeat.
	if (detail_enabled && hyperreal_detail > 0.01) {
		float near_micro = (1.0 - smoothstep(14.0, 62.0, distance_to_eye)) * hyperreal_detail;
		vec2 micro_uv = uv * 3.17 + vec2(0.61, 0.29);
		vec3 micro_n = texture(normal_map, micro_uv).rgb * 2.0 - 1.0;
		surface_normal = normalize(mix(surface_normal, normalize(surface_normal + micro_n * micro_detail_strength * 0.42), near_micro));
		float micro_var = dot(texture(albedo_map, micro_uv).rgb, vec3(0.333)) - 0.5;
		surface_color *= 1.0 + micro_var * 0.14 * near_micro;
	}
	vec3 broad = texture(albedo_map, uv * 0.163 + vec2(0.21, 0.47)).rgb;
	surface_color = mix(surface_color, mix(surface_color, broad, 0.6), far_mix);
	float macro = macro_noise(ground_position);
	float large = large_noise(ground_position);
	surface_color = mix(surface_color, surface_color * ground_tint.rgb * 1.7, tint_amount * smoothstep(-0.35, 0.55, macro * 0.6 + large * 0.6));
	// Erosion: wet, greener gullies and pale sediment fans.
	float flow = smoothstep(0.25, 0.85, masks.r);
	float sediment = smoothstep(0.15, 0.7, masks.g);
	surface_color = mix(surface_color, surface_color * flow_tint.rgb * 1.6, flow * 0.55);
	surface_color = mix(surface_color, mix(surface_color, sediment_tint.rgb, 0.55), sediment * 0.6);
	surface_roughness = mix(surface_roughness, 0.55, flow * 0.4);
	// Steep slopes expose rock.
	vec3 n = normalize(world_normal);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	// At altitude, eroded rock breaks through thinner soil on gentler slopes.
	float upland = smoothstep(25.0, 115.0, world_position.y);
	float grain = dot(broad, vec3(0.3, 0.5, 0.2));
	slope += upland * (0.105 + macro * 0.07 + (grain - 0.4) * 0.18);
	// A second scan is only resident on grassland palettes above low detail.
	// Keep wet banks and incised streams bare. Fade the metre-scale detail out.
	if (meadow) {
		vec2 pasture_uv = ground_position * 0.37;
		vec3 turf = texture(sward_color, pasture_uv).rgb;
		vec2 blades = texture(sward_normal, pasture_uv).rg * 2.0 - 1.0;
		float cover = smoothstep(-0.62, 0.48, macro + (grain - 0.32) * 2.3 + 0.48 * macro_noise(ground_position * 6.7));
		cover *= smoothstep(wet_level + 0.4, wet_level + 1.8, world_position.y) * (1.0 - flow * 0.6);
		cover *= (1.0 - smoothstep(0.07, 0.25, slope)) * (1.0 - far_mix * 0.75);
		surface_color = mix(surface_color, turf * vec3(0.68, 0.85, 0.65), cover);
		surface_normal.xy = mix(surface_normal.xy, blades * 0.65, cover);
		surface_roughness = mix(surface_roughness, 0.86, cover);
	}
	// The heightfield mesh has normals but no UV tangent array. Lift each texture
	// gradient into world space before blending, then project onto the local slope.
	vec3 relief = vec3(surface_normal.x, 0.0, -surface_normal.y);
	float rock = smoothstep(slope_start, slope_end, slope + macro * 0.05 - flow * 0.04);
	float blend_b = masks.b;
	float rock_b = blend_b > 0.001 ? smoothstep(slope_start_b, slope_end_b, slope + macro * 0.05 - flow * 0.04) : 0.0;
	vec3 rock_sample = vec3(0.0);
	if (rock > 0.001 || rock_b > 0.001) {
		// Blend projected samples, never UV coordinates: interpolating UVs stretches
		// stone into long streaks at changes of axis, especially far from the origin.
		vec3 w = abs(n);
		w *= w;
		w *= w;
		w /= max(w.x + w.y + w.z, 0.001);
		vec3 p = world_position / (cliff ? 27.0 : 7.5);
		vec3 wall_relief;
		if (detail_enabled) {
			stone(p, w, rock_sample, wall_relief);
		} else {
			vec2 wall = w.x > w.z ? p.zy : p.xy;
			vec2 face_n = texture(rock_normal, wall).rg * 2.0 - 1.0;
			rock_sample = texture(rock_albedo, wall).rgb;
			wall_relief = w.x > w.z ? vec3(0.0, -face_n.y, face_n.x) : vec3(face_n.x, -face_n.y, 0.0);
		}
		if (cliff) {
			// A second, larger projection holds crevices at ridge distance. Break
			// up level snow bands and the scan's repeat with the erosion masks.
			vec3 strata;
			vec3 fault;
			vec3 q = world_position / 175.0 + vec3(large * 0.15, flow * 0.05, macro * 0.04);
			stone(q, w, strata, fault);
			rock_sample = mix(rock_sample, strata, far_mix * 0.88);
			wall_relief = mix(wall_relief, fault * 2.0, far_mix);
			rock_sample = mix(rock_sample, vec3(dot(rock_sample, vec3(0.3, 0.55, 0.15))), 0.72);
			rock_sample = max(rock_sample * 1.55 - 0.24, vec3(0.05));
		} else {
			vec2 strata_uv = vec2(p.x * 0.68 + p.z * 0.73, p.y - p.z * 0.13) * 0.10;
			rock_sample = mix(rock_sample, texture(rock_albedo, strata_uv).rgb, far_mix * 0.75);
		}
		rock_sample *= 0.9 + 0.22 * macro + 0.1 * large;
		vec3 rock_color = rock_sample * rock_tint.rgb;
		float rock_any = mix(rock, rock_b, blend_b);
		surface_color = mix(surface_color, rock_color, rock);
		relief = mix(relief, wall_relief, rock_any);
		surface_roughness = mix(surface_roughness, 0.86, rock_any);
	}
	// Sand along the shore, then the damp band just above the water.
	float shore = shore_band > 0.0 ? 1.0 - smoothstep(wet_level + shore_band * 0.6, wet_level + shore_band, world_position.y + macro * 0.4) : 0.0;
	surface_color = mix(surface_color, shore_tint.rgb * (0.48 + 0.36 * grain + macro * 0.09), shore * (1.0 - rock) * 0.85);
	float shore_wet = 1.0 - smoothstep(wet_level, wet_level + 0.9, world_position.y);
	float wet = max(shore_wet, rain_wetness * (0.65 + 0.35 * hyperreal_detail));
	surface_color *= 1.0 - wet * 0.30;
	surface_roughness = mix(surface_roughness, 0.24, wet * 0.82);
	// Snow above the snow line; it slides off the steepest faces.
	float snow_edge = snow_line + large * 40.0 + macro * 6.0;
	float scour = cliff ? (rock_sample.g - 0.55) * rock : 0.0;
	float snow = smoothstep(snow_edge, snow_edge + 25.0, world_position.y + scour * 38.0) * (1.0 - smoothstep(0.22, 0.42, slope - scour * 0.23));
	surface_color = mix(surface_color, snow_tint.rgb * (0.8 + macro * 0.1 + large * 0.06), snow);
	surface_roughness = mix(surface_roughness, 0.6, snow);
	// Aerial view: distant ground converges on the region's macro colour and loses normal detail.
	surface_color = mix(surface_color, far_tint.rgb * (0.85 + large * 0.15) * (1.0 - rock * 0.2) + snow * 0.35, far_mix * (0.33 - rock * 0.27) * (1.0 - snow));
	float variation = sin(ground_position.x * 0.19 + sin(ground_position.y * 0.13));
	ALBEDO = surface_color * (0.94 + variation * 0.06 * (1.0 - far_mix) + macro * 0.05) * albedo_scale;
	if (blend_b > 0.001) {
		ALBEDO = mix(ALBEDO, neighbour_ground(uv, far_mix, macro, large, flow, sediment, slope, rock_sample, world_position.y, variation), blend_b);
	}
	if (cliff) {
		// Distant relief remains legible beyond the directional shadow cascades.
		float shade = 0.66 + 0.34 * smoothstep(-0.49, 0.36, large + 0.32 * macro);
		ALBEDO *= masks.a * mix(1.0, shade, far_mix);
	}
	float minimum = roughness_bias < 0.0 ? 0.38 : 0.52;
	ROUGHNESS = clamp(surface_roughness + roughness_bias, min(minimum, mix(minimum, 0.4, wet)), 1.0);
	float strength = normal_strength * (0.76 - (cliff ? 0.62 - rock * 0.54 : 0.62) * far_mix) * (1.0 - 0.55 * snow);
	vec3 perturbed = normalize(n + strength * (relief - n * dot(n, relief)));
	NORMAL = mat3(VIEW_MATRIX) * perturbed;
	METALLIC = 0.0;
	SPECULAR = mix(0.25, 0.48, clamp(wet * 0.85 + hyperreal_detail * 0.12, 0.0, 1.0));
}
