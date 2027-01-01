// The curly wool that every felt prop is made of, laid on from three sides.
const int CURLY = 0;
const int CHECKED = 1;
const int THREAD = 2;
const int WOOD = 3;
const int POLISHED = 4;
const int GLOW = 5;
const int SHORT = 6;
const int SATIN = 7;

uniform vec4 dyes[24]; // The color, and what it is made of.
// Red is the curls. Green and blue are which way they slope.
uniform sampler2D wool : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 sides(vec3 n) {
	vec3 w = n * n;
	w *= w;
	return w / max(w.x + w.y + w.z, 0.0001);
}

vec3 curls(vec3 p, vec3 w, float scale) {
	return texture(wool, p.zy * scale).rgb * w.x + texture(wool, p.xz * scale + 0.37).rgb * w.y + texture(wool, p.xy * scale + 0.71).rgb * w.z;
}

// The slopes of whichever side counts most, turned back into space.
vec3 spread(vec3 curl, vec3 n, vec3 p, vec3 w, float scale) {
	vec2 s = (curl.gb - 0.5) * 2.0;
	return w.x > max(w.y, w.z) ? vec3(0.0, s.y, s.x) : (w.y > w.z ? vec3(s.x, 0.0, s.y) : vec3(s, 0.0));
}
