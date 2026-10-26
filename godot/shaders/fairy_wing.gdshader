shader_type spatial;
render_mode cull_disabled, blend_add, unshaded, depth_draw_never;
// Fairy wings (scripts/fairy.gd): a dragonfly-like outline cut from the quad, fine veins, a thin-film
// shimmer that shifts with the view angle and a glowing rim. UV: u across the wing, v from root to tip.

uniform vec4 tint : source_color = vec4(.6, 1.0, .9, 1.0);
uniform float shimmer = 1.0;
uniform float energy = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Teardrop wing: narrow at the root (v = 0), widest at two thirds, rounded tip.
	float v = UV.y;
	float width = sin(clamp(v, 0.0, 1.0) * 3.14159) * (.55 + .45 * v);
	float edge = abs(p.x) / max(width, .001);
	if (edge > 1.0 || v > .98) discard;
	float veins = smoothstep(.92, 1.0, abs(sin(v * 18.0 + p.x * 3.0))) * .5 + smoothstep(.9, 1.0, abs(sin(p.x * 9.0 - v * 4.0))) * .35;
	float rim = smoothstep(.75, 1.0, edge);
	float facing = abs(dot(NORMAL, VIEW));
	vec3 film = .5 + .5 * cos(6.2831 * (facing * 1.4 + v * .6 + vec3(0.0, .33, .67)));
	vec3 col = mix(tint.rgb, film, .45 * shimmer) * (.18 + veins * .6 + rim * .9);
	ALBEDO = col * energy;
	ALPHA = .85;
}
