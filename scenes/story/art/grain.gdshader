shader_type canvas_item;
render_mode blend_mul;
// Paper tooth and slightly uneven ink over everything, HUD included.
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = SCREEN_UV * vec2(1280.0, 720.0);
	float g = 0.93 + 0.07 * n(p * vec2(0.9, 0.35)) - 0.09 * step(0.985, h(floor(p * 0.8))) - 0.05 * n(p * 0.02);
	vec2 q = SCREEN_UV - 0.5;
	COLOR = vec4(vec3(g - dot(q, q) * 0.28) * vec3(1.0, 0.985, 0.95), 1.0);
}
