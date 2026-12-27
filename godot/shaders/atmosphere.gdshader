shader_type sky;

uniform vec4 zenith : source_color = vec4(0.12, 0.3, 0.5, 1.0);
uniform vec4 horizon : source_color = vec4(0.65, 0.77, 0.8, 1.0);
uniform vec4 cloud_tint : source_color = vec4(0.85, 0.9, 0.96, 1.0);
uniform vec3 sun_direction = vec3(0.3, 0.7, 0.6);
uniform bool cloud_detail = true;
uniform bool daylight = false;
uniform sampler2D sky_map : source_color, filter_linear_mipmap, repeat_enable;
// Realm skies: up to two bodies (kind 0 moon, 1 blue planet, 2 gas giant, 3 eclipse), a star field,
// rays around the sun, the 22° halo and a rainbow opposite the sun. Size 0 hides a body.
uniform vec3 body_a_dir = vec3(0.0, 1.0, 0.0);
uniform float body_a_size = 0.0;
uniform vec4 body_a_color : source_color = vec4(1.0);
uniform vec4 body_a_second : source_color = vec4(1.0);
uniform float body_a_kind = 0.0;
uniform float body_a_ring = 0.0;
uniform vec3 body_b_dir = vec3(0.0, 1.0, 0.0);
uniform float body_b_size = 0.0;
uniform vec4 body_b_color : source_color = vec4(1.0);
uniform vec4 body_b_second : source_color = vec4(1.0);
uniform float body_b_kind = 0.0;
uniform float body_b_ring = 0.0;
uniform float stars = 0.0;
uniform float rays = 0.0;
uniform float halo = 0.0;
uniform float rainbow = 0.0;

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

vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// A lit sphere seen from inside the sky: rgb and coverage.
vec4 body(vec3 d, vec3 dir, float size, vec3 c1, vec3 c2, float kind, float ring, vec3 sun) {
	vec3 b = normalize(dir);
	if (size <= 0.0 || dot(d, b) < cos(min(size * 2.6, 1.5))) return vec4(0.0);
	vec3 t = normalize(cross(b, abs(b.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 bt = cross(t, b);
	vec2 uv = vec2(dot(d, t), dot(d, bt)) / size;
	float r2 = dot(uv, uv);
	vec4 result = vec4(0.0);
	if (kind > 2.5) {
		// Eclipse: a black disc with a burning corona and long streamers.
		float r = sqrt(r2);
		float corona = exp(-max(r - 1.0, 0.0) * 5.0) * (0.8 + 0.4 * noise2(vec2(atan(uv.y, uv.x) * 5.0, r * 2.0)));
		if (r < 1.0) return vec4(c1, 1.0);
		return vec4(c2 * 2.4, clamp(corona, 0.0, 1.0));
	}
	if (r2 < 1.0) {
		float z = sqrt(1.0 - r2);
		vec3 n = normalize(t * uv.x + bt * uv.y - b * z);
		vec2 p = uv / (1.0 + z) * 3.0;
		vec3 color = c1;
		if (kind < 0.5) {
			float maria = smoothstep(0.45, 0.7, noise2(p * 1.3 + 4.0));
			float craters = smoothstep(0.72, 0.9, noise2(p * 7.0)) * 0.35;
			color = mix(c1, c2, maria * 0.7) * (1.0 - craters);
		} else if (kind < 1.5) {
			float land = noise2(p * 2.2 + 1.3) * 0.65 + noise2(p * 5.1) * 0.35;
			color = mix(c1, c2, smoothstep(0.5, 0.56, land));
			float cloud = noise2(p * 3.4 + 7.0) * 0.6 + noise2(p * 9.0 + 2.0) * 0.4;
			color = mix(color, vec3(0.95), smoothstep(0.55, 0.7, cloud) * 0.85);
			color = mix(color, vec3(0.45, 0.65, 1.0), pow(1.0 - z, 3.0) * 0.8);
		} else {
			float lat = uv.y + noise2(p * 2.5) * 0.18;
			color = mix(c1, c2, 0.5 + 0.5 * sin(lat * 15.0 + noise2(p * 1.5) * 2.0));
			color = mix(color, c1 * 1.3, smoothstep(0.86, 0.95, noise2(p * 4.0 + 9.0)) * 0.4);
		}
		float light = max(dot(n, normalize(sun)), 0.0);
		result = vec4(color * (0.07 + 0.93 * light), 1.0);
	} else {
		// A thin glow around moons and planets.
		float glow = exp(-(sqrt(r2) - 1.0) * (kind > 0.5 && kind < 1.5 ? 14.0 : 9.0));
		result = vec4(kind > 0.5 && kind < 1.5 ? vec3(0.45, 0.65, 1.0) : c1, glow * 0.22);
	}
	if (ring > 0.0) {
		vec2 q = vec2(uv.x, uv.y / 0.26);
		float rr = length(q);
		float band = smoothstep(1.3, 1.36, rr) * (1.0 - smoothstep(2.1, 2.25, rr)) * (0.55 + 0.45 * sin(rr * 38.0));
		bool hidden = r2 < 1.0 && uv.y > 0.0;
		if (!hidden && band > 0.0) result = vec4(mix(result.rgb, mix(c1, c2, 0.4) * 0.9, band * ring), max(result.a, band * ring));
	}
	return result;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float elevation = max(direction.y, 0.0);
	vec3 color = mix(horizon.rgb, zenith.rgb, pow(elevation, 0.48));
	vec3 sun_dir = normalize(sun_direction);
	if (stars > 0.0 && direction.y > -0.02) {
		vec2 p = direction.xz / (abs(direction.y) + 1.0) * 260.0;
		vec2 cell = floor(p);
		float h = hash21(cell);
		vec2 g = fract(p) - 0.5 - (vec2(hash21(cell + 7.1), hash21(cell + 3.3)) - 0.5) * 0.6;
		float star = step(1.0 - 0.06 * stars, h) * smoothstep(0.16, 0.0, length(g)) * (0.4 + 0.6 * hash21(cell + 1.9));
		color += vec3(0.9, 0.93, 1.0) * star * stars * smoothstep(-0.02, 0.15, direction.y) * 1.6;
	}
	vec4 a = body(direction, body_a_kind > 2.5 ? sun_dir : body_a_dir, body_a_size, body_a_color.rgb, body_a_second.rgb, body_a_kind, body_a_ring, sun_dir);
	color = mix(color, a.rgb, a.a);
	vec4 b = body(direction, body_b_dir, body_b_size, body_b_color.rgb, body_b_second.rgb, body_b_kind, body_b_ring, sun_dir);
	color = mix(color, b.rgb, b.a);
	if (daylight && direction.y > 0.0) {
		// Upper hemisphere of Kloofendal. Match the solar azimuth to the key light
		// and bend the elevation between horizon, sun (48 degrees) and zenith.
		vec2 axis = normalize(sun_dir.xz);
		float az = atan(dot(direction.xz, vec2(-axis.y, axis.x)), dot(direction.xz, axis));
		float angle = asin(clamp(direction.y, 0.0, 1.0));
		float solar = asin(clamp(sun_dir.y, 0.01, 0.99));
		float v = angle + (radians(48.0) - solar) * min(angle / solar, (1.570796 - angle) / (1.570796 - solar));
		vec2 uv = vec2(0.596 + az / 6.283185, clamp(1.0 - v / 1.570796, 0.003, 0.997));
		vec3 daylight_sky = textureLod(sky_map, uv, AT_CUBEMAP_PASS ? 2.0 : 0.0).rgb;
		color = mix(color, daylight_sky * 0.94 + color * 0.1, smoothstep(0.0, 0.12, direction.y));
	} else if (cloud_detail && direction.y > 0.02) {
		// Static layered clouds: no TIME and no per-frame radiance recapture on mobile.
		vec2 p = direction.xz / (direction.y + 0.24) * 2.2;
		float shape = noise2(p) * 0.57 + noise2(p * 2.03 + 13.2) * 0.28 + noise2(p * 4.07) * 0.15;
		float coverage = smoothstep(0.52, 0.73, shape);
		coverage *= smoothstep(0.02, 0.18, direction.y);
		float silver = smoothstep(0.52, 0.64, shape) - smoothstep(0.64, 0.76, shape);
		vec3 clouds = cloud_tint.rgb * (0.72 + shape * 0.3) + silver * 0.06;
		color = mix(color, clouds, coverage * 0.84);
	}
	float sun = max(dot(direction, sun_dir), 0.0);
	color += cloud_tint.rgb * (pow(sun, 64.0) * 0.08 + smoothstep(0.9994, 0.9998, sun) * 0.35 * (body_a_kind > 2.5 && body_a_size > 0.0 ? 0.0 : 1.0));
	if (rays > 0.0) {
		vec3 t = normalize(cross(sun_dir, vec3(0.0, 1.0, 0.0)));
		vec3 bt = cross(t, sun_dir);
		float angle = atan(dot(direction, t), dot(direction, bt));
		float beam = 0.5 + 0.5 * sin(angle * 22.0 + noise2(vec2(angle * 3.0, 0.0)) * 4.0);
		color += cloud_tint.rgb * pow(sun, 9.0) * beam * rays * 0.22;
	}
	if (halo > 0.0) {
		float ring = acos(clamp(dot(direction, sun_dir), -1.0, 1.0));
		color += mix(vec3(1.0, 0.75, 0.45), vec3(0.85, 0.9, 1.0), smoothstep(0.37, 0.4, ring)) * exp(-pow((ring - 0.384) / 0.012, 2.0)) * halo * 0.35;
	}
	if (rainbow > 0.0 && direction.y > 0.0) {
		float angle = acos(clamp(dot(direction, -sun_dir), -1.0, 1.0));
		// A fairy-tale bow, wider than the 42° of a real one so it clears the mountains.
		float band = (angle - 0.86) / 0.07;
		float strength = smoothstep(0.0, 0.15, band) * (1.0 - smoothstep(0.85, 1.0, band)) * smoothstep(0.0, 0.08, direction.y);
		color += hue((1.0 - band) * 0.78) * strength * rainbow * 0.42;
	}
	// Below the horizon (seen past the far plane over open sea) the haze continues instead of a dark band.
	if (direction.y < 0.0) color = mix(horizon.rgb, horizon.rgb * 0.82, clamp(-direction.y * 2.5, 0.0, 1.0));
	COLOR = color;
}
