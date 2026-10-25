shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;
// Anime cel shading: hard-banded toon diffuse and specular from the engine, a warm shade tint so
// shadows read as colour instead of grey, a soft fresnel rim and optional self-glow for accents.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.82, 0.72, 0.86, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform float rim = 0.12;
uniform float glow = 0.0;
uniform float gloss = 0.35;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Slightly under unit albedo so sky ambient and bloom keep hair and skin colours saturated.
	ALBEDO = albedo.rgb * 0.8 * mix(shade.rgb, vec3(1.0), 0.5 + 0.5 * facing);
	ROUGHNESS = 1.0 - gloss;
	SPECULAR = gloss * 0.25;
	EMISSION = mix(rim_color.rgb, albedo.rgb, 0.5) * pow(1.0 - facing, 3.0) * rim + albedo.rgb * glow;
}
