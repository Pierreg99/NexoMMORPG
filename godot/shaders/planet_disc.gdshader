shader_type canvas_item;
// Local orbital chart. A lit atmosphere over a three-octave mineral or
// ocean surface, with a ring in front of and behind the planet.
uniform vec4 ocean : source_color;
uniform vec4 land : source_color;
uniform vec4 air : source_color;
uniform float planet_seed;
uniform float era;
uniform bool rings;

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
	vec3 sun = normalize(vec3(-0.88 + era * 0.66, -0.5, 0.3));
	float core = sqrt(max(1.0 - r*r, 0.0));
	vec3 n = vec3(p, core);
	vec2 map = p * 4.8 + core * vec2(0.9, 0.3) + planet_seed;
	float field = relief(map) * 0.60 + relief(map * 2.5) * 0.26 + relief(map * 6.7) * 0.14;
	vec3 rock = mix(ocean.rgb, land.rgb, smoothstep(0.48, 0.53, field)) * (0.46 + field);
	rock = mix(rock, vec3(0.96), smoothstep(0.70, 0.90, field + abs(p.y) * 0.12) * 0.62);
	float diffuse = max(dot(n, sun), 0.0);
	float rim = pow(1.0 - core, 3.0);
	vec3 surface = rock * (0.10 + diffuse) + air.rgb * rim * (0.25 + 0.78 * diffuse);
	vec3 space = air.rgb * exp(-abs(r - 1.0) * 9.0) * 0.37;
	float stars = smoothstep(0.992, 1.0, hash(floor(UV * 103.0) + planet_seed));
	space += stars * vec3(0.75, 0.8, 1.0);
	vec3 color = mix(surface, space, smoothstep(0.98, 1.01, r));
	vec2 q = mat2(vec2(0.95, 0.31), vec2(-0.31, 0.95)) * p;
	float orbit = length(q * vec2(1.0, 4.2));
	if (rings && (r > 1.0 || q.y > 0.0)) {
		float band = smoothstep(1.13, 1.19, orbit) * (1.0 - smoothstep(1.39, 1.51, orbit));
		color = mix(color, mix(air.rgb, vec3(1.0), 0.48), band * (0.53 + 0.25 * sin(orbit * 91.0)));
	}
	COLOR = vec4(color, 1.0 - smoothstep(1.36, 1.51, r));
}
