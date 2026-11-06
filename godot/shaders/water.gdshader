shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.035, 0.24, 0.29, 0.82);
uniform bool lava = false;
uniform bool motion_enabled = true;
uniform float animation_seconds = 0.0;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.7;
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
		float wave_a = dot(p, vec2(0.85, 0.35)) * 2.0 + t * 0.9 + sin(p.y * 0.2) * 0.8;
		float wave_b = dot(p, vec2(-0.28, 0.96)) * 3.5 - t * 1.2 + sin(p.x * 0.15) * 1.1;
		float wave_c = dot(p, vec2(0.56, 0.82)) * 6.8 + t * 1.7;
		float ripples = sin(wave_a) * 0.65 + sin(wave_b) * 0.35;
		float distance_fade = 1.0 / (1.0 + length(VERTEX) * 0.018);
		vec2 slope = (cos(wave_a) * vec2(0.85, 0.35) * 0.18 + cos(wave_b) * vec2(-0.28, 0.96) * 0.09 + cos(wave_c) * vec2(0.56, 0.82) * 0.035) * ripple_strength * distance_fade;
		NORMAL_MAP = normalize(vec3(slope, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
		float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);
		ALBEDO = mix(tint.rgb * (0.82 + ripples * 0.09), vec3(0.25, 0.47, 0.51), fresnel * 0.42);
		ROUGHNESS = 0.34 + (1.0 - distance_fade) * 0.15 + ripples * 0.025;
		ALPHA = clamp(tint.a + fresnel * 0.12, 0.0, 1.0);
	}
	METALLIC = 0.0;
	SPECULAR = lava ? 0.35 : 0.22;
}
