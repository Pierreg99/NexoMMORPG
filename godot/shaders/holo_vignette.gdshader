shader_type canvas_item;
// Full-screen damage and danger feedback: a red edge glow on hits and a slow pulse at low health.
// Fully transparent at rest, so it never changes the scene when nothing happens.

uniform float hurt = 0.0;
uniform float danger = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.18, 0.22, 1.0);
uniform float pulse = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.45, 1.35, length(p * vec2(0.82, 1.0)));
	float strength = clamp(hurt * 0.75 + danger * (0.25 + 0.15 * sin(TIME * 4.0) * pulse), 0.0, 0.85);
	COLOR = vec4(tint.rgb, edge * strength);
}
