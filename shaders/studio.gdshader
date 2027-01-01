shader_type sky;
// What the felt sees when it looks around: a photo studio, never shown. A big
// warm softbox up on the left, a cool wall on the right, and the wooden table
// throwing a little orange back up from below. It lights the shaded sides and
// gives satin and sequins something to reflect.

uniform vec3 key : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 cool : source_color = vec3(0.56, 0.60, 0.82);
uniform vec3 table : source_color = vec3(0.46, 0.27, 0.18);

float panel(vec3 d, vec3 at, float size, float soft) {
	return smoothstep(size, size + soft, dot(d, normalize(at)));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(cool * 0.42, vec3(0.80, 0.70, 0.62) * 0.62, smoothstep(0.55, -0.55, d.x));
	c = mix(table * 0.62, c, smoothstep(-0.25, 0.20, d.y));
	c += key * 3.4 * panel(d, vec3(-0.62, 0.62, 0.48), 0.83, 0.10);
	c += vec3(1.0, 0.72, 0.58) * 1.3 * panel(d, vec3(0.75, 0.42, -0.60), 0.90, 0.07);
	COLOR = c;
}
