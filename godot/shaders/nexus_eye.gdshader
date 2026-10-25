shader_type canvas_item;
// Nexus Eye scan filter over the 3D scene: cool desaturation, fine scanlines, a cyan grid that is
// strongest toward the edges, a glowing frame and the sonar ring of the activation pulse. One screen
// read and a handful of ALU ops; the HUD panels drawn after it stay untouched.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float strength = 0.0;
uniform float pulse = -1.0;
uniform float aspect = 1.6;
uniform float motion = 1.0;
uniform float warn = 0.0;
uniform vec4 tint : source_color = vec4(0.31, 0.95, 1.0, 1.0);

void fragment() {
	vec3 scene = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 cool = mix(scene, vec3(luma) * vec3(0.74, 0.98, 1.08), 0.6) * 0.93;
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float dist = length(p);
	// Anti-aliased grid lines, faint in the centre so the view stays readable.
	vec2 g = p * 16.0;
	vec2 cell = abs(fract(g) - 0.5);
	vec2 w = fwidth(g) * 1.2;
	float grid = max(smoothstep(0.5 - w.x, 0.5, cell.x), smoothstep(0.5 - w.y, 0.5, cell.y));
	float vig = smoothstep(0.35, 1.0, dist);
	vec2 q = abs(UV - 0.5) * 2.0;
	float frame = smoothstep(0.9, 1.0, max(q.x, q.y));
	float scan = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.7);
	float sweep = smoothstep(0.97, 1.0, 1.0 - abs(fract(UV.y * 0.5 - TIME * 0.16 * motion) * 2.0 - 1.0));
	float ring = 0.0;
	if (pulse >= 0.0) {
		ring = exp(-pow((dist - pulse) * 14.0, 2.0)) * (1.0 - clamp(pulse / 1.3, 0.0, 1.0));
	}
	float flicker = 1.0 - warn * 0.3 * step(0.5, fract(TIME * 6.0));
	vec3 col = cool * (0.93 + 0.07 * scan);
	col += tint.rgb * (grid * (0.03 + 0.12 * vig) + vig * 0.09 + frame * 0.4 + sweep * 0.05 + ring * 0.6) * flicker;
	COLOR = vec4(mix(scene, col, strength), 1.0);
}
