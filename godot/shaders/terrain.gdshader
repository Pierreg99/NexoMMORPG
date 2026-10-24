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
	if (detail_enabled) {
		// A second, broad photographic sample breaks the six-metre tile repetition.
		vec2 broad_uv = ground_position * 0.047 + vec2(0.31, 0.57);
		surface_color = mix(surface_color, texture(albedo_map, broad_uv).rgb, 0.24);
	}
	float variation = sin(ground_position.x * 0.19 + sin(ground_position.y * 0.13));
	ALBEDO = surface_color * (0.94 + variation * 0.10);
	ROUGHNESS = clamp(texture(roughness_map, UV).r + roughness_bias, 0.3, 1.0);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
	METALLIC = 0.0;
	SPECULAR = 0.35;
}
