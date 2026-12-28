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
uniform vec2 solar_phase = vec2(0.0);
uniform float rays = 0.0;
uniform float halo = 0.0;
uniform float rainbow = 0.0;
uniform bool planetary = false;
uniform bool desktop_sky = false;
uniform bool aurora = false;
uniform float cloud_density = 1.0;
uniform vec3 pole = vec3(0.0, 1.0, 0.0);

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

// The ring radii are in planet radii. Use the same gaps for the bright
// particles and for the shadow cast onto the cloud tops below them.
float ring_density(float radius, bool detail) {
	float inner = smoothstep(1.16, 1.34, radius) * (1.0 - smoothstep(1.69, 1.72, radius));
	float outer = smoothstep(1.75, 1.78, radius) * (1.0 - smoothstep(2.03, 2.08, radius));
	float dust = inner * (0.66 + 0.2 * smoothstep(1.45, 1.5, radius)) + outer * 0.46;
	if (detail) {
		dust *= 0.85 + 0.19 * noise2(vec2(radius * 154.0, 0.0)) + 0.09 * sin(radius * 73.0);
		dust *= 0.54 + 0.46 * smoothstep(0.0, 0.015, abs(radius - 1.94));
	}
	return dust;
}

// Relief and cloud motion are frozen in planet space. Lighting and the
// planet's position change with the era, never with the render clock.
vec3 planet_surface(vec3 n, vec3 c1, vec3 c2, float kind, bool detail) {
	vec2 p = n.xy / (1.0 - n.z * 0.65);
	if (kind < 0.5) {
		float plains = noise2(p * 4.0) * 0.68 + noise2(p * 13.0) * 0.32;
		if (detail) plains += (noise2(p * 43.0) - 0.5) * 0.18;
		return mix(c1, c2, smoothstep(0.26, 0.77, plains));
	}
	if (kind < 1.5) {
		// Coastline detail, a thin shelf of shallow water and high clouds.
		float land = noise2(p * 5.2 + 1.3) * 0.66 + noise2(p * 14.0) * 0.34;
		float ice = smoothstep(0.81, 0.98, abs(n.y) + (land - 0.5) * 0.17);
		if (detail) {
			land += (noise2(p * 29.0) - 0.5) * 0.19 + (noise2(p * 75.0) - 0.5) * 0.12;
			p.x += (noise2(p * 6.0) - 0.5) * 0.14;
		}
		vec3 sea = c1 * (0.66 + 0.54 * smoothstep(0.43, 0.53, land));
		vec3 ground = mix(sea, c2, smoothstep(0.51, 0.54, land));
		vec2 wind = p * vec2(7.5, 15.0);
		float cloud = noise2(wind) * 0.65 + noise2(wind * 2.7) * 0.35;
		if (detail) cloud += (noise2(wind * 5.0) - 0.5) * 0.25;
		return mix(ground, vec3(0.96, 0.98, 1.0), max(ice, smoothstep(0.43, 0.78, cloud)));
	}
	// Zonal winds shear the giant's cloud layers along small circles of latitude.
	float lat = dot(n, pole);
	float warp = noise2(p * 6.0) - 0.5;
	float jet = lat + warp * 0.045;
	float bands = 0.5 + 0.27 * sin(jet * 18.0) + 0.16 * sin(jet * 34.0);
	if (detail) {
		jet += (noise2(p * 21.0) - 0.5) * 0.016;
		bands += 0.12 * sin(jet * 92.0) + 0.08 * sin(jet * 154.0 + warp);
	}
	vec3 gas = mix(c1, c2, clamp(bands, 0.0, 1.0));
	return mix(gas, vec3(1.0, 0.98, 0.92), 0.24 * smoothstep(0.3, 0.47, abs(jet)) * (1.0 - smoothstep(0.57, 0.63, abs(jet))));
}

// Unit sphere at (0, 0, 1/size). The ray hits the sphere and the inclined
// ring plane at different depths, so the far half disappears behind the globe.
vec4 orbit(vec3 ray, vec3 sun, float size, vec3 c1, vec3 c2, float kind, float ring, bool detail, float pixel) {
	float dist = 1.0 / size;
	float feather = min(0.65 * pixel * dist, 0.08);
	vec3 center = vec3(0.0, 0.0, dist);
	float radius = length(ray.xy) * dist;
	float chord = sqrt(max(1.0 - radius * radius, 0.0));
	float hit = dist * ray.z - chord;
	vec3 n = normalize(ray * hit - center);
	float light = dot(n, sun);
	vec3 haze = kind < 1.5 ? vec3(0.42, 0.73, 1.0) : mix(c1, vec3(1.0), 0.45);
	float glow = kind < 0.5 ? 0.0 : smoothstep(-0.2, 0.65, light) * 0.55;
	float edge = max(radius - 1.0, 0.0);
	vec4 result = vec4(haze, glow * exp(-edge * 29.0));
	if (radius < 1.0 + feather) {
		vec3 surface = planet_surface(n, c1, c2, kind, detail);
		float shade = 1.0;
		float incidence = dot(sun, pole);
		if (ring > 0.0 && abs(incidence) > 0.001) {
			float to_ring = -dot(n, pole) / incidence;
			if (to_ring > 0.0) shade -= 0.62 * ring_density(length(n + sun * to_ring), false);
		}
		float diffuse = 0.045 + 1.02 * max(light + 0.06, 0.0) * shade;
		float rim = pow(1.0 - chord, 3.0);
		float coverage = 1.0 - smoothstep(1.0 - feather, 1.0 + feather, radius);
		float opacity = mix(result.a, 1.0, coverage);
		vec3 lit = surface * diffuse + haze * rim * glow;
		result = vec4(mix(haze, lit, coverage / max(opacity, 0.001)), opacity);
	}
	float tilt = dot(ray, pole);
	if (ring > 0.0 && tilt < -0.001) {
		float depth = center.z * pole.z / tilt;
		if (depth < hit || radius >= 1.0) {
			vec3 point = ray * depth - center;
			float rr = length(point);
			if (rr > 1.16 && rr < 2.08) {
				float a = ring * ring_density(rr, detail);
				float to_sun = max(-dot(point, sun), 0.0);
				float shadow = smoothstep(0.93, 1.06, length(point + sun * to_sun));
				vec3 ice = mix(c1, vec3(0.98, 0.93, 0.88), 0.56) * (0.16 + 0.9 * shadow);
				float coverage = mix(result.a, 1.0, a);
				result = vec4(mix(result.rgb, ice, a / max(coverage, 0.001)), coverage);
			}
		}
	}
	return result;
}

// A lit sphere seen from inside the sky: rgb and coverage.
vec4 body(vec3 d, vec3 dir, float size, vec3 c1, vec3 c2, float kind, float ring, vec3 sun, float pixel) {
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
		if (planetary && desktop_sky && cloud_detail) {
			float angle = atan(uv.y, uv.x);
			float ray = noise2(vec2(angle * 28.0, r * 2.0));
			float limb = exp(-abs(r - 1.0) * 28.0);
			corona *= 0.35 + ray * 1.2;
			float flare = 2.4 * exp(-length(uv - vec2(-0.74, 0.67)) * 6.0);
			vec3 emission = mix(c2 * 1.6, vec3(1.0, 0.91, 0.73), limb) + flare;
			vec3 radiance = mix(c1, emission, smoothstep(0.965, 1.01, r));
			return vec4(radiance, r < 1.0 ? 1.0 : min(1.0, corona + limb + flare));
		}
		if (r < 1.0) return vec4(c1, 1.0);
		return vec4(c2 * 2.4, clamp(corona, 0.0, 1.0));
	}
	if (planetary) {
		vec3 ray = vec3(dot(d, t), dot(d, bt), dot(d, b));
		vec3 light_dir = vec3(dot(sun, t), dot(sun, bt), dot(sun, b));
		return orbit(ray, light_dir, size, c1, c2, kind, ring, desktop_sky && cloud_detail, pixel);
	}
	// The fantasy realms keep their original lunar palette and silhouettes.
	if (r2 < 1.0) {
		float z = sqrt(1.0 - r2);
		vec3 n = normalize(t * uv.x + bt * uv.y - b * z);
		vec2 p = uv / (1.0 + z) * 3.0;
		float maria = smoothstep(0.45, 0.7, noise2(p * 1.3 + 4.0));
		float craters = smoothstep(0.72, 0.9, noise2(p * 7.0)) * 0.35;
		vec3 color = mix(c1, c2, maria * 0.7) * (1.0 - craters);
		float light = max(dot(n, normalize(sun)), 0.0);
		result = vec4(color * (0.07 + 0.93 * light), 1.0);
	} else {
		float glow = exp(-(sqrt(r2) - 1.0) * 9.0);
		result = vec4(c1, glow * 0.22);
	}
	return result;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float elevation = max(direction.y, 0.0);
	vec3 color = mix(horizon.rgb, zenith.rgb, pow(elevation, 0.48));
	vec3 sun_dir = normalize(sun_direction);
	bool fine_sky = desktop_sky && cloud_detail;
	// Angular width of one pixel for subpixel stars and distant moon silhouettes.
	float pixel = planetary && fine_sky ? max(length(dFdx(direction)), 0.0001) : 0.001;
	if (planetary) {
		// Thin upper atmosphere above a warmer haze at low elevations.
		color = mix(horizon.rgb, zenith.rgb, 1.0 - exp(-elevation * 3.6));
	}
	if (stars > 0.0 && direction.y > -0.02) {
		vec2 p = direction.xz / (abs(direction.y) + 1.0) * 260.0;
		vec2 cell = floor(p);
		float h = hash21(cell);
		vec2 g = fract(p) - 0.5 - (vec2(hash21(cell + 7.1), hash21(cell + 3.3)) - 0.5) * 0.6;
		if (planetary && fine_sky) {
			// A sparse field of luminous stars over a broad, mottled dust lane.
			float magnitude = pow(hash21(cell + 1.9), 4.0);
			float footprint = pixel * 260.0 / (elevation + 1.0);
			float halo_size = clamp(0.38 * footprint, 0.07, 0.19) + 0.055 * magnitude;
			float light = exp(-dot(g, g) / (halo_size * halo_size));
			vec3 tint = mix(vec3(0.64, 0.81, 1.0), vec3(1.0, 0.82, 0.58), hash21(cell + 5.3));
			float arc = dot(direction, vec3(0.54, 0.73, 0.42));
			float dust = exp(-arc * arc * 24.0) * noise2(p * 0.044) * noise2(p * 0.12);
			vec3 field = vec3(0.13, 0.18, 0.26) * dust;
			field += tint * step(0.94, h) * light * (0.24 + magnitude * 1.26);
			color += field * stars * smoothstep(0.05, 0.36, elevation);
		} else {
			float star = step(1.0 - 0.06 * stars, h) * smoothstep(0.16, 0.0, length(g)) * (0.4 + 0.6 * hash21(cell + 1.9));
			color += vec3(0.9, 0.93, 1.0) * star * stars * smoothstep(-0.02, 0.15, direction.y) * 1.6;
		}
	}
	vec4 a = body(direction, body_a_kind > 2.5 ? sun_dir : body_a_dir, body_a_size, body_a_color.rgb, body_a_second.rgb, body_a_kind, body_a_ring, sun_dir, pixel);
	color = mix(color, a.rgb, a.a);
	vec4 b = body(direction, body_b_dir, body_b_size, body_b_color.rgb, body_b_second.rgb, body_b_kind, body_b_ring, sun_dir, pixel);
	color = mix(color, b.rgb, b.a);
	if (planetary) color = mix(horizon.rgb, color, smoothstep(0.0, 0.16, elevation));
	if (planetary && aurora && fine_sky && elevation > 0.12) {
		// Borealis' polar curtain, strongest in the northern sky.
		vec2 north = direction.xz / max(length(direction.xz), 0.001);
		float base = 0.52 + 0.10 * sin(north.x * 6.0) + 0.09 * noise2(north * 8.0);
		float height = elevation - base;
		float rays_mask = 0.4 + 0.6 * noise2(north * 91.0);
		float curtain = smoothstep(-0.04, 0.0, height) * exp(-max(height, 0.0) * 11.0);
		vec3 emission = mix(vec3(0.11, 0.94, 0.67), vec3(0.48, 0.26, 0.89), smoothstep(0.0, 0.13, height));
		color += emission * (curtain * rays_mask * max(-north.y, 0.0) * 0.4) * (1.0 - a.a * 0.75);
	}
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
	} else if (cloud_detail && direction.y > 0.02 && (!planetary || cloud_density > 0.0)) {
		// Static layered clouds: no TIME and no per-frame radiance recapture on mobile.
		vec2 p = direction.xz / (direction.y + 0.24) * 2.2;
		if (planetary) p += body_a_dir.xz * 7.0;
		float shape = noise2(p) * 0.57 + noise2(p * 2.03 + 13.2) * 0.28 + noise2(p * 4.07) * 0.15;
		if (planetary && fine_sky) {
			shape += (noise2(p * 9.7) - 0.5) * 0.12 + (noise2(p * 24.0) - 0.5) * 0.06;
		}
		float coverage = smoothstep(0.52, 0.73, shape);
		if (planetary) coverage *= cloud_density * mix(1.0, 0.36, smoothstep(0.17, 0.7, elevation));
		coverage *= smoothstep(0.02, 0.18, direction.y);
		float silver = smoothstep(0.52, 0.64, shape) - smoothstep(0.64, 0.76, shape);
		vec3 clouds = cloud_tint.rgb * (0.72 + shape * 0.3) + silver * 0.06;
		color = mix(color, clouds, coverage * 0.84);
	}
	float sun = max(dot(direction, sun_dir), 0.0);
	if (planetary && body_a_kind > 2.5) {
		// Leave the eclipsing disc dark. The atmosphere and streamers
		// brighten outside its silhouette.
		sun *= smoothstep(body_a_size * 0.97, body_a_size * 1.2, length(cross(direction, sun_dir)));
	}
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
	// Keep the realm's own eclipse, rings and moons visible through twilight.
	float night = solar_phase.x;
	float dusk = solar_phase.y;
	if (night + dusk > 0.0) {
		float low = exp(-elevation * 3.8);
		vec3 amber = mix(vec3(0.16, 0.12, 0.26), vec3(1.0, 0.37, 0.11), low);
		color = mix(color, amber * (0.46 + 0.54 * sun) + color * 0.34, dusk * 0.81);
		vec3 dark = mix(vec3(0.006, 0.012, 0.047), vec3(0.048, 0.086, 0.15), low);
		dark += color * (planetary ? 0.39 : 0.093);
		if (!planetary && direction.y > 0.0) {
			vec2 coords = direction.xz / (1.0 + elevation) * 184.0;
			float h = hash21(floor(coords));
			float spark = 1.0 - smoothstep(0.01, 0.16, length(fract(coords) - 0.5));
			dark += vec3(0.58, 0.81, 1.0) * spark * step(0.957, h) * smoothstep(0.04, 0.32, elevation);
			if (body_a_size < 0.001 && body_b_size < 0.001) {
				float radius = length(direction - sun_dir);
				float moon = 1.0 - smoothstep(0.044, 0.047, radius);
				float rock = noise2(direction.xz * 91.0) * 0.24 + 0.65;
				dark += vec3(0.7, 0.82, 1.0) * (moon * rock + 0.23 * exp(-radius * 10.0));
			}
		}
		color = mix(color, dark, night);
	}
	COLOR = color;
}
