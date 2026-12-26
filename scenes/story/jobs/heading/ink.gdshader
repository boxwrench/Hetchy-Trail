shader_type canvas_item;
// Screenprint: the lit heading reduced to a handful of flat inks, hatched where
// two inks meet. Goes on the TextureRect that shows the heading's viewport.
uniform vec2 scroll = vec2(0.0);     // keeps the hatching still against the rock
const vec3 INKS[6] = vec3[6](
	vec3(0.066, 0.098, 0.113), vec3(0.129, 0.196, 0.211), vec3(0.302, 0.251, 0.200),
	vec3(0.604, 0.376, 0.204), vec3(0.867, 0.624, 0.290), vec3(0.957, 0.886, 0.722));

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 p = UV * vec2(1280.0, 720.0) + scroll;
	float v = pow(dot(c, vec3(0.35, 0.5, 0.15)), 0.62) * 5.6;
	float hatch = abs(fract((p.x + p.y * 0.9) / 7.0) - 0.5) * 2.0;
	float edge = step(1.0 - smoothstep(0.35, 0.95, fract(v)), hatch * 0.98);
	vec3 ink = INKS[int(clamp(floor(v) + edge, 0.0, 5.0))];
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float red = smoothstep(0.55, 0.8, (hi - lo) / max(hi, 0.001)) * step(c.g, c.r * 0.52) * step(0.16, hi);
	ink = mix(ink, vec3(0.80, 0.27, 0.13), red);
	float blue = step(c.r * 1.08, c.b) * step(0.2, hi);
	ink = mix(ink, vec3(0.33, 0.52, 0.55) * (0.55 + hi * 0.7), blue * 0.8);
	COLOR = vec4(ink, 1.0);
}
