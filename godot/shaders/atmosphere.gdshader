shader_type sky;

uniform vec4 zenith : source_color = vec4(0.12, 0.3, 0.5, 1.0);
uniform vec4 horizon : source_color = vec4(0.65, 0.77, 0.8, 1.0);
uniform vec4 cloud_tint : source_color = vec4(0.85, 0.9, 0.96, 1.0);
uniform vec3 sun_direction = vec3(0.3, 0.7, 0.6);
uniform bool cloud_detail = true;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float elevation = max(direction.y, 0.0);
	vec3 color = mix(horizon.rgb, zenith.rgb, pow(elevation, 0.48));
	if (cloud_detail && direction.y > 0.02) {
		// Static layered clouds: no TIME and no per-frame radiance recapture on mobile.
		vec2 p = direction.xz / (direction.y + 0.24) * 2.2;
		float shape = noise2(p) * 0.57 + noise2(p * 2.03 + 13.2) * 0.28 + noise2(p * 4.07) * 0.15;
		float coverage = smoothstep(0.52, 0.73, shape);
		coverage *= smoothstep(0.02, 0.18, direction.y);
		float silver = smoothstep(0.52, 0.64, shape) - smoothstep(0.64, 0.76, shape);
		vec3 clouds = cloud_tint.rgb * (0.72 + shape * 0.3) + silver * 0.06;
		color = mix(color, clouds, coverage * 0.84);
	}
	float sun = max(dot(direction, normalize(sun_direction)), 0.0);
	color += cloud_tint.rgb * (pow(sun, 64.0) * 0.08 + smoothstep(0.9994, 0.9998, sun) * 0.35);
	// Below the horizon (seen past the far plane over open sea) the haze continues instead of a dark band.
	if (direction.y < 0.0) color = mix(horizon.rgb, horizon.rgb * 0.82, clamp(-direction.y * 2.5, 0.0, 1.0));
	COLOR = color;
}
