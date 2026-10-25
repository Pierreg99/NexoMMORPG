shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool detail_enabled = true;
uniform float roughness_bias : hint_range(-0.3, 0.3) = 0.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
// Worldscale layers: steep-slope rock, low-frequency ground tint and a wet shoreline band.
uniform vec4 rock_tint : source_color = vec4(0.82, 0.8, 0.78, 1.0);
uniform float slope_start = 0.16;
uniform float slope_end = 0.34;
uniform vec4 ground_tint : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wet_level = -100.0;
varying vec3 world_position;
varying vec3 world_normal;

float macro_noise(vec2 p) {
	return sin(p.x * 0.031 + sin(p.y * 0.023) * 2.0) * 0.5 + sin(p.y * 0.047 - p.x * 0.017) * 0.35 + sin((p.x + p.y) * 0.083) * 0.15;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 ground_position = world_position.xz;
	vec3 surface_color = texture(albedo_map, UV).rgb;
	vec3 surface_normal = texture(normal_map, UV).rgb * 2.0 - 1.0;
	float surface_roughness = texture(roughness_map, UV).r;
	if (detail_enabled) {
		// Blend complete PBR samples, including the rotated tangent-space normal.
		vec2 rotated_uv = vec2(-UV.y, UV.x) + vec2(0.37, 0.19);
		float blend = smoothstep(-0.65, 0.65, sin(ground_position.x * 0.11) * cos(ground_position.y * 0.09));
		surface_color = mix(surface_color, texture(albedo_map, rotated_uv).rgb, blend * 0.7);
		vec3 second_normal = texture(normal_map, rotated_uv).rgb * 2.0 - 1.0;
		second_normal.xy = vec2(second_normal.y, -second_normal.x);
		surface_normal = normalize(mix(surface_normal, second_normal, blend * 0.7));
		surface_roughness = mix(surface_roughness, texture(roughness_map, rotated_uv).r, blend * 0.7);
	}
	float macro = macro_noise(ground_position);
	// Patchy, low-frequency tint (moss, dry grass, frost) instead of one flat ground color.
	surface_color = mix(surface_color, surface_color * ground_tint.rgb * 1.7, tint_amount * smoothstep(-0.35, 0.55, macro));
	// Steep slopes expose rock. Balanced/Cinematic project it along the dominant axis to avoid stretching.
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float rock = smoothstep(slope_start, slope_end, slope + macro * 0.05);
	if (rock > 0.001) {
		vec2 rock_uv = UV * 0.8;
		if (detail_enabled) {
			vec3 w = abs(world_normal);
			rock_uv = (w.x > w.z ? world_position.zy : world_position.xy) / 6.0 * 0.8;
			rock_uv = mix(rock_uv, UV * 0.8, smoothstep(0.55, 0.8, w.y));
		}
		vec3 rock_color = texture(rock_albedo, rock_uv).rgb * rock_tint.rgb;
		vec3 rock_n = texture(rock_normal, rock_uv).rgb * 2.0 - 1.0;
		surface_color = mix(surface_color, rock_color, rock);
		surface_normal = normalize(mix(surface_normal, rock_n, rock));
		surface_roughness = mix(surface_roughness, 0.86, rock);
	}
	// Damp band above the water line: darker and glossier, as wet sand and mud are.
	float wet = 1.0 - smoothstep(wet_level, wet_level + 0.9, world_position.y);
	surface_color *= 1.0 - wet * 0.32;
	surface_roughness = mix(surface_roughness, 0.42, wet * 0.8);
	float variation = sin(ground_position.x * 0.19 + sin(ground_position.y * 0.13));
	ALBEDO = surface_color * (0.94 + variation * 0.06 + macro * 0.05);
	float minimum = roughness_bias < 0.0 ? 0.38 : 0.52;
	ROUGHNESS = clamp(surface_roughness + roughness_bias, min(minimum, mix(minimum, 0.4, wet)), 1.0);
	NORMAL_MAP = surface_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength * 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.25;
}
