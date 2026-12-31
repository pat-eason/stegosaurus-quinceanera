shader_type spatial;
// Shows where the next snip will go: a pale shape with a moving dashed edge.
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 snips[3];
uniform int count = 0;

const float WIDE = 1.3;

float inside(vec2 p) {
	vec2 d = p - vec2(snips[0].y * 0.25 * WIDE, 0.2 + snips[0].z * 0.3);
	if (snips[0].x < 0.5) return 1.0 - (abs(d.x) / 0.115 + abs(d.y) / 0.145);
	if (snips[0].x < 1.5) return 1.0 - length(d) / 0.088;
	return d.x > 0.001 || d.x < -0.15 ? -1.0 : min((d.x + 0.15) * 0.75 - abs(d.y), -d.x + 0.02) * 9.0;
}

void fragment() {
	vec2 p = vec2(UV.x * 0.5 * WIDE, UV.y);
	float here = inside(p);
	if (here < 0.0) discard;
	bool edge = here < 0.22;
	bool dash = fract((p.x + p.y) * 14.0 - TIME * 0.8) < 0.6;
	ALBEDO = vec3(1.0, 0.95, 0.86);
	ALPHA = edge && dash ? 0.95 : 0.35;
}
