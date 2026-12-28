shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;

// A clock inset in the anchor. Three arcs record permanent interventions.
// All animation uses the same controllable clock as the other energy fields.
uniform vec4 tint : source_color;
uniform float animation_seconds = 0.0;
uniform bool motion_enabled = true;
uniform float stage = 0.0;
uniform float era = 1.0;

float ring(float r, float radius, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(r - radius));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aa = max(fwidth(r), 0.001);
	float a = atan(p.x + 0.00001, -p.y);
	float clock = motion_enabled ? animation_seconds : 0.0;
	float direction = era - 1.0;
	// Light bends into two counter-rotating currents behind the brass armillary.
	float flow = clock * (0.32 * direction + 0.11);
	float spiral = r * 9.0 + flow + sin(3.0 * a + flow * 0.5) * 0.36;
	float flux = 0.5 + 0.5 * sin(a * 2.0 + spiral + sin(spiral * 1.7 - a * 4.0));
	float dust = pow(flux, 4.0) * smoothstep(0.1, 0.58, r);
	float haze = (0.09 + dust * 0.35) * (1.0 - smoothstep(0.55, 0.88, r));
	// At a distance blend individual ticks away before they alias.
	float minute = abs(fract(a * (60.0 / TAU) + 0.5) - 0.5);
	float ticks = (1.0 - smoothstep(0.035, 0.065 + aa * 5.0, minute))
		* ring(r, 0.924, 0.027, aa) * (1.0 - smoothstep(0.011, 0.055, aa));
	float sector = fract(a / TAU + 1.0) * 3.0;
	float arc = smoothstep(0.015, 0.026, fract(sector)) * (1.0 - smoothstep(0.974, 0.985, fract(sector)));
	float restored = step(floor(sector) + 1.0, stage);
	float selected = 1.0 - step(0.5, abs(floor(sector) - era));
	float band = ring(r, 0.826, 0.019, aa) * arc;
	float etching = ticks + ring(r, 0.876, 0.003, aa) + ring(r, 0.986, 0.008, aa);
	vec3 marks = mix(tint.rgb * (0.25 + 1.5 * selected), vec3(0.22, 1.0, 0.57), restored);
	ALBEDO = vec3(0.008, 0.015, 0.036) + tint.rgb * (haze + etching * 0.96) + marks * band;
	ALPHA = (0.58 + 0.42 * clamp(etching + band + dust, 0.0, 1.0))
		* (1.0 - smoothstep(0.99, 1.0, r)) * (1.0 - smoothstep(44.0, 75.0, length(VERTEX)));
}
