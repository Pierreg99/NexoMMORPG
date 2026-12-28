shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Distant forests. A baked cutout of the near tree costs one quad per instance.
// The tree stays upright on hills and tilts toward overhead flight views.
uniform sampler2D silhouettes : filter_linear_mipmap, repeat_disable;
uniform vec4 crown : source_color;
uniform vec4 wood : source_color;
uniform float frost = 0.0;
uniform float slot = 0.0;
uniform float fade_start = 150.0;
varying float shade;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz,
		smoothstep(0.35, 0.95, abs(INV_VIEW_MATRIX[2].y))));
	vec3 pos = base + right * VERTEX.x * length(MODEL_MATRIX[0].xyz)
		+ up * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = pos;
	// Approximate the rounded canopy, keeping both sides in the same light.
	NORMAL = normalize(vec3(0.0, 0.85, 0.0) + (UV.x - 0.5) * 1.6 * right + INV_VIEW_MATRIX[2].xyz * 0.48);
	shade = 0.81 + INSTANCE_CUSTOM.r * 0.38;
	float variant = slot == 0.0 ? step(0.5, INSTANCE_CUSTOM.r) : slot;
	UV.x = (UV.x + variant) * 0.25;
}

void fragment() {
	float distance_m = length(VERTEX);
	vec4 tree = texture(silhouettes, UV);
	if (tree.a < mix(0.28, 0.115, smoothstep(230.0, 950.0, distance_m))) discard;
	// Same dither and overlap as the solid silhouettes on the low profile.
	float fade = clamp((distance_m - fade_start) / 40.0, 0.0, 1.0);
	if (fade < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;
	vec3 leaf = mix(crown.rgb, vec3(0.82, 0.88, 0.95), frost * tree.r);
	ALBEDO = mix(leaf * (0.075 + tree.r * 0.41), wood.rgb * 0.31, tree.g) * shade;
	ROUGHNESS = 0.92;
}
