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
	c = mix(c, shore_tint_b.rgb * (0.9 + macro * 0.08), shore * (1.0 - rock) * 0.85);
	c *= 1.0 - (1.0 - smoothstep(wet_level_b, wet_level_b + 0.9, y)) * 0.32;
	float snow_edge = snow_line_b + large * 40.0 + macro * 6.0;
	float snow = smoothstep(snow_edge, snow_edge + 25.0, y) * (1.0 - smoothstep(0.22, 0.42, slope));
	c = mix(c, snow_tint.rgb * (0.95 + macro * 0.04), snow);
	c = mix(c, far_tint_b.rgb * (0.85 + large * 0.15) * (1.0 - rock * 0.2) + snow * 0.35, far_mix * 0.35 * (1.0 - snow));
	return c * (0.94 + variation * 0.06 * (1.0 - far_mix) + macro * 0.05) * albedo_scale_b;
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
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float rock = smoothstep(slope_start, slope_end, slope + macro * 0.05 - flow * 0.04);
	float blend_b = masks.b;
	float rock_b = blend_b > 0.001 ? smoothstep(slope_start_b, slope_end_b, slope + macro * 0.05 - flow * 0.04) : 0.0;
	vec3 rock_sample = vec3(0.0);
	if (rock > 0.001 || rock_b > 0.001) {
		vec3 w = abs(world_normal);
		vec2 rock_uv = (w.x > w.z ? world_position.zy : world_position.xy) / 6.0 * 0.8;
		rock_uv = mix(rock_uv, uv * 0.8, smoothstep(0.55, 0.8, w.y));
		rock_sample = texture(rock_albedo, rock_uv).rgb;
		rock_sample = mix(rock_sample, texture(rock_albedo, rock_uv * 0.11 + vec2(0.3, 0.6)).rgb, far_mix * 0.6);
		vec3 rock_color = rock_sample * rock_tint.rgb * (0.92 + large * 0.1);
		vec3 rock_n = texture(rock_normal, rock_uv).rgb * 2.0 - 1.0;
		float rock_any = mix(rock, rock_b, blend_b);
		surface_color = mix(surface_color, rock_color, rock);
		surface_normal = normalize(mix(surface_normal, rock_n, rock_any));
		surface_roughness = mix(surface_roughness, 0.86, rock_any);
	}
	// Sand along the shore, then the damp band just above the water.
	float shore = shore_band > 0.0 ? 1.0 - smoothstep(wet_level + shore_band * 0.6, wet_level + shore_band, world_position.y + macro * 0.4) : 0.0;
	surface_color = mix(surface_color, shore_tint.rgb * (0.9 + macro * 0.08), shore * (1.0 - rock) * 0.85);
	float wet = 1.0 - smoothstep(wet_level, wet_level + 0.9, world_position.y);
	surface_color *= 1.0 - wet * 0.32;
	surface_roughness = mix(surface_roughness, 0.42, wet * 0.8);
	// Snow above the snow line; it slides off the steepest faces.
	float snow_edge = snow_line + large * 40.0 + macro * 6.0;
	float snow = smoothstep(snow_edge, snow_edge + 25.0, world_position.y) * (1.0 - smoothstep(0.22, 0.42, slope));
	surface_color = mix(surface_color, snow_tint.rgb * (0.95 + macro * 0.04), snow);
	surface_roughness = mix(surface_roughness, 0.6, snow);
	// Aerial view: distant ground converges on the region's macro colour and loses normal detail.
	surface_color = mix(surface_color, far_tint.rgb * (0.85 + large * 0.15) * (1.0 - rock * 0.2) + snow * 0.35, far_mix * 0.35 * (1.0 - snow));
	float variation = sin(ground_position.x * 0.19 + sin(ground_position.y * 0.13));
	ALBEDO = surface_color * (0.94 + variation * 0.06 * (1.0 - far_mix) + macro * 0.05) * albedo_scale;
	if (blend_b > 0.001) {
		ALBEDO = mix(ALBEDO, neighbour_ground(uv, far_mix, macro, large, flow, sediment, slope, rock_sample, world_position.y, variation), blend_b);
	}
	float minimum = roughness_bias < 0.0 ? 0.38 : 0.52;
	ROUGHNESS = clamp(surface_roughness + roughness_bias, min(minimum, mix(minimum, 0.4, wet)), 1.0);
	NORMAL_MAP = surface_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength * 0.72 * (1.0 - far_mix * 0.7);
	METALLIC = 0.0;
	SPECULAR = 0.25;
}
