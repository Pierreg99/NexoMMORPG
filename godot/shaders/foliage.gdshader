shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Vertex colors carry the authored albedo and baked ambient occlusion of each flora mesh.
// MultiMesh custom data: rgb = per-instance tint, a = wind phase.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_texture = false;
uniform bool bark_detail = false;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_rough : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.12;
uniform float sway_height = 3.0;
uniform float roughness = 0.82;
uniform float translucency = 0.25;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength = 0.0;
uniform bool motion_enabled = true;
uniform float wind_seconds = 0.0;
varying float tip;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.a * 6.2831 + origin.x * 0.13 + origin.z * 0.11;
	tip = clamp(VERTEX.y / sway_height, 0.0, 1.0);
	float bend = pow(tip, 1.6) * sway;
	float t = motion_enabled ? wind_seconds : 0.0;
	float gust = sin(t * 1.3 + phase) * 0.7 + sin(t * 2.9 + phase * 1.7) * 0.3;
	VERTEX.x += bend * gust;
	VERTEX.z += bend * gust * 0.45 * cos(phase);
	COLOR.rgb *= mix(vec3(1.0), INSTANCE_CUSTOM.rgb * 2.0, step(0.001, INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.g + INSTANCE_CUSTOM.b));
}

void fragment() {
	// Authored vertex colors are sRGB; light them in linear space like texture albedo.
	vec3 base = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * tint.rgb;
	ROUGHNESS = roughness;
	if (use_texture) {
		// Bark is already a photograph. Preserve its grain under the canopy;
		// the vertex colours add root occlusion and species tint.
		base = texture(albedo_map, UV).rgb * (vec3(0.29) + COLOR.rgb * 1.38);
		if (bark_detail) {
			// Tapered procedural branches have UVs but no tangent stream.
			// Build a cotangent frame from their screen-space derivatives.
			vec3 dx = cross(dFdy(VERTEX), NORMAL);
			vec3 dy = cross(NORMAL, dFdx(VERTEX));
			vec3 u = dx * dFdx(UV.x) + dy * dFdy(UV.x);
			vec3 v = dx * dFdx(UV.y) + dy * dFdy(UV.y);
			float scale = inversesqrt(max(1e-10, max(dot(u, u), dot(v, v))));
			vec2 groove = texture(bark_normal, UV).rg * 2.0 - 1.0;
			NORMAL = normalize(NORMAL + (u * groove.x - v * groove.y) * scale * 0.85);
			ROUGHNESS = mix(roughness, texture(bark_rough, UV).r, 0.75);
		}
	}
	ALBEDO = base;
	SPECULAR = 0.3;
	BACKLIGHT = base * translucency;
	EMISSION = emission_color.rgb * emission_strength * (0.4 + tip * 0.6);
}
