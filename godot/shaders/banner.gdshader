shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// A territory banner (territories.gd): cloth hanging from its top bar, waving more toward the hem.
// The art (cloth shape, emblem, name) is baked from territory_emblem.gd; outside the cloth is cut away.
// Banners are two of these back to back; `flip` keeps both sides of one cloth moving together.

uniform sampler2D emblem : source_color, filter_linear_mipmap, repeat_disable;
uniform float motion = 1.0;
uniform float flip = 1.0;
uniform float phase = 0.0;
uniform float glow = 0.0;

void vertex() {
	float x = flip > 0.0 ? UV.x : 1.0 - UV.x;
	float t = TIME * motion + phase;
	float hang = UV.y;
	VERTEX.z += sin(t * 1.7 + hang * 3.4 + x * 2.2) * 0.16 * hang * flip * motion;
	VERTEX.x += sin(t * 1.1 + hang * 2.0) * 0.05 * hang * motion;
}

void fragment() {
	vec4 art = texture(emblem, UV);
	if (art.a < 0.5) {
		discard;
	}
	ALBEDO = art.rgb;
	EMISSION = art.rgb * (0.16 + glow * 0.45);
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
}
