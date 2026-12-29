shader_type canvas_item;
// Deep water and stirred mud as flat inks, hatched where two meet.
uniform vec2 cam; uniform float zoom = 1.0;
uniform vec2 lamp; uniform vec2 lamp2;
uniform vec4 mud[8]; uniform int muds = 0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
void fragment() {
	vec2 w = (UV * vec2(1280.0, 720.0) - vec2(640.0, 360.0)) / zoom + cam;
	float hatch = abs(fract((w.x + w.y * 0.9) / 8.0) - 0.5) * 2.0;
	float wob = n(w * 0.022 + vec2(TIME * 0.1, 0.0)) * 40.0;
	float dark = smoothstep(120.0, 720.0, w.y) * 0.80;
	float l = min(length((w - lamp) * vec2(0.85, 1.15)) + wob * 0.6, length((w - lamp2) * vec2(1.0, 1.0)) * 1.7 + wob * 0.6);
	dark *= smoothstep(60.0, 330.0, l);
	float v = dark * 5.0;
	float a = (floor(v) + step(1.0 - smoothstep(0.35, 0.95, fract(v)), hatch * 0.98)) / 5.0;
	vec3 c = vec3(0.045, 0.105, 0.125);
	float m = 0.0;
	for (int i = 0; i < muds; i++) {
		float d = length((w - mud[i].xy) * vec2(0.72, 1.25)) + (wob - 20.0) * 1.6;
		m = max(m, (1.0 - smoothstep(mud[i].z * 0.45, mud[i].z * 1.25, d)) * min(mud[i].w * 1.7, 1.0));
	}
	float mv = m * 4.0;
	float ma = (floor(mv) + step(1.0 - smoothstep(0.35, 0.95, fract(mv)), hatch * 0.98)) / 4.0;
	vec3 mc = mix(vec3(0.27, 0.20, 0.14), vec3(0.42, 0.31, 0.20), step(0.5, n(w * 0.03 - vec2(TIME * 0.15, 0.0))));
	mc = mix(mc, c, a * 0.45);
	float ok = step(0.0, w.y);
	COLOR = vec4(mix(c, mc, ma), max(a, ma * 0.96) * ok);
}
