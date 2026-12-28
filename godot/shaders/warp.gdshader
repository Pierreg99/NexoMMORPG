shader_type canvas_item;
// Star-gate warp: star streaks rushing past in the realm's colour, a tunnel glow and a white flash at
// the peak while the destination is built.

uniform float progress = 0.0;
uniform float direction = 0.0;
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
	if (direction != 0.0) {
		// During an era jump the clock expands towards the traveler. The hand
		// turns back for the past and forward for the future.
		float radius = 0.14 + 0.56 * progress * progress;
		float aa = 1.5 * SCREEN_PIXEL_SIZE.y;
		float hand = fract(a - direction * progress * progress * 0.91 + 0.25);
		float marks = abs(fract(a * 60.0 + 0.5) - 0.5);
		float hours = abs(fract(a * 12.0 + 0.5) - 0.5);
		float size = mix(0.018, 0.058, 1.0 - smoothstep(0.02, 0.05, hours));
		float ticks = (1.0 - smoothstep(0.02, 0.05 + aa * 6.0 / radius, marks))
			* smoothstep(radius - size - aa, radius - size, r) * (1.0 - smoothstep(radius, radius + aa, r));
		float edge = 1.0 - smoothstep(aa, aa * 2.0, abs(r - radius - 0.007));
		float sweep = fract(-direction * hand);
		float beam = exp(-sweep * 32.0) * smoothstep(0.015, 0.06, r) * (1.0 - smoothstep(radius - aa, radius, r));
		color = color * 0.47 + tint.rgb * (ticks * 1.5 + edge + beam * 0.9);
	}
	float white = smoothstep(0.82, 1.0, progress);
	float cover = smoothstep(0.0, 0.4, progress);
	vec3 peak = direction == 0.0 ? vec3(1.0) : mix(vec3(0.045), tint.rgb, 0.27);
	COLOR = vec4(mix(tunnel + color * progress, peak, white), max(cover, white));
}
