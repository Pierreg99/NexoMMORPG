shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool detail_enabled = true;
uniform float roughness_bias : hint_range(-0.3, 0.3) = 0.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
varying vec2 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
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
	float variation = sin(ground_position.x * 0.19 + sin(ground_position.y * 0.13));
	ALBEDO = surface_color * (0.94 + variation * 0.10);
	ROUGHNESS = clamp(surface_roughness + roughness_bias, roughness_bias < 0.0 ? 0.38 : 0.52, 1.0);
	NORMAL_MAP = surface_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength * 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.25;
}
