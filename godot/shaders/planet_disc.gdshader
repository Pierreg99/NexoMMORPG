shader_type canvas_item;
// Local orbital chart. A lit atmosphere over a warped mineral or
// ocean surface, with a ring in front of and behind the planet.
uniform vec4 ocean : source_color;
uniform vec4 land : source_color;
uniform vec4 air : source_color;
uniform float planet_seed;
uniform float era;
uniform bool rings;
uniform bool ice;
uniform bool volcanic;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.103, 0.097, 0.118));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float relief(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 3.0;
	float r = length(p);
	vec3 sun = normalize(vec3(-0.88 + era * 0.72, -0.5, 0.38));
	float core = sqrt(max(1.0 - r*r, 0.0));
	vec3 n = vec3(p, core);
	vec2 q = mat2(vec2(0.95, 0.31), vec2(-0.31, 0.95)) * p;
	float orbit = length(q * vec2(1.0, 4.2));
	float shell = exp(-abs(r - 1.0) * 14.0);
	vec3 color = air.rgb * shell * 0.65;
	float opacity = shell;
	if (r < 1.01) {
		// Normal-based coordinates compress the terrain towards the limb.
		vec2 chart = (p + core * vec2(0.41, 0.22)) * 4.35 + planet_seed;
		vec2 warped = chart + vec2(relief(chart * 1.2), relief(chart * 2.4 + 8.0)) * 0.94;
		float grain = relief(warped * 33.0);
		float field = relief(warped) * 0.47 + relief(warped * 2.7) * 0.24
			+ relief(warped * 6.7) * 0.14 + relief(warped * 14.0) * 0.09 + grain * 0.06;
		float elevation = field + (ice ? 0.10 : 0.0);
		float shelf = smoothstep(0.39, 0.50, elevation);
		float continent = smoothstep(0.498, 0.508, elevation);
		vec3 sea = mix(ocean.rgb * 0.24, ocean.rgb * 0.81 + air.rgb * 0.24, shelf);
		vec3 rock = land.rgb * (0.32 + grain * 0.45 + field);
		float frost = elevation + abs(q.y) * 0.21;
		if (!volcanic) {
			rock = mix(rock, vec3(0.93, 0.96, 1.0), smoothstep(0.72, 0.87, frost));
		}
		vec3 albedo = mix(sea, rock, continent);
		float clouds = relief(warped * vec2(1.1, 2.4) + 32.0) * 0.65 + field * 0.35;
		albedo = mix(albedo, vec3(0.95), smoothstep(0.59, 0.76, clouds) * (volcanic ? 0.18 : 0.71));
		float day = dot(n, sun);
		float diffuse = max(day, 0.0);
		float rim = pow(1.0 - core, 3.0);
		float glint = pow(max(dot(n, normalize(sun + vec3(0.0, 0.0, 1.0))), 0.0), 52.0);
		float shade = 1.0;
		if (rings) {
			float shadow = length(vec2(q.x, (q.y + core * 0.33) * 4.2));
			shade -= 0.33 * smoothstep(1.04, 1.12, shadow) * (1.0 - smoothstep(1.33, 1.47, shadow));
		}
		vec3 lit = (albedo * (0.075 + diffuse * 1.2) + vec3(0.52 * glint * (1.0 - continent))) * shade;
		if (volcanic) {
			lit += vec3(1.0, 0.39, 0.04) * (1.0 - smoothstep(0.0, 0.018, abs(field - 0.45))) * grain;
		}
		lit += air.rgb * rim * (0.26 + 0.81 * smoothstep(-0.3, 0.6, day));
		color = mix(lit, color, smoothstep(0.994, 1.008, r));
		opacity = 1.0;
	}
	if (rings && (r > 1.0 || q.y > 0.0)) {
		float band = smoothstep(1.13, 1.19, orbit) * (1.0 - smoothstep(1.39, 1.50, orbit));
		band *= 0.6 + 0.25 * sin(orbit * 91.0) + 0.12 * sin(orbit * 218.0);
		color = mix(color, mix(air.rgb, vec3(1.0), 0.48), band);
		opacity = max(opacity, smoothstep(0.0, 0.35, band));
	}
	COLOR = vec4(color, opacity);
}
