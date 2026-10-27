shader_type canvas_item;
// Star-gate warp: star streaks rushing past in the realm's colour, a tunnel glow and a white flash at
// the peak while the destination is built.

uniform float progress = 0.0;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	vec3 color = vec3(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float slices = layer == 0 ? 140.0 : 230.0;
		float id = floor(a * slices) + float(layer) * 997.0;
		float h = hash(id);
		float speed = 0.35 + h * 0.9;
		float head = fract(h * 7.31 + TIME * speed * (0.6 + progress * 2.8)) * 1.3;
		float tail = 0.03 + progress * progress * 0.45;
		float streak = smoothstep(head - tail, head, r) * (1.0 - smoothstep(head, head + 0.012, r));
		streak *= step(0.45, hash(id + 3.1)) * smoothstep(0.03, 0.2, r);
		color += mix(tint.rgb, vec3(1.0), 0.35 + 0.5 * hash(id + 1.7)) * streak * (1.6 - float(layer) * 0.6);
	}
	vec3 tunnel = tint.rgb * (0.18 + 0.25 * exp(-r * 5.0)) * progress;
	float white = smoothstep(0.82, 1.0, progress);
	float cover = smoothstep(0.0, 0.4, progress);
	COLOR = vec4(mix(tunnel + color * progress, vec3(1.0), white), max(cover, white));
}
