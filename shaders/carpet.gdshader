shader_type spatial;
render_mode cull_back, specular_disabled;
// What lies over a carpet: red in the mask is dirt, green is which way the pile
// was last brushed. Clean pile leans toward or away from us, light or dark.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform vec2 span = vec2(3.0, 2.1);
uniform float glow = 0.0;
varying vec2 at;

void vertex() {
	at = UV;
}

void fragment() {
	vec2 state = texture(mask, at).rg;
	vec4 wool = texture(fibers, at * span * 0.9);
	vec4 fluff = texture(fibers, at * span * 0.23 + 0.4);
	float dirt = smoothstep(0.30, 0.52, state.r + (wool.r - 0.5) * 0.35);
	vec3 gray = mix(vec3(0.27, 0.22, 0.20), vec3(0.47, 0.41, 0.36), smoothstep(0.3, 0.8, wool.r * 0.8 + fluff.b * 0.3));
	// Crumbs, because it was that kind of party.
	float crumb = step(0.80, texture(fibers, at * span * 2.3 + 0.17).r) * step(0.42, fluff.g);
	gray = mix(gray, vec3(0.86, 0.66, 0.36), crumb * 0.8);
	gray = mix(gray, vec3(0.95, 0.55, 0.08), glow * 0.45);
	float lean = (state.g - 0.5) * 2.0;
	vec3 pile = lean > 0.0 ? vec3(1.0, 0.95, 0.85) : vec3(0.12, 0.02, 0.10);
	float pressed = smoothstep(0.12, 0.7, abs(lean)) * (0.22 + 0.10 * wool.r);
	ALBEDO = mix(pile, gray, dirt);
	ROUGHNESS = 1.0;
	ALPHA = mix(pressed, 0.93, dirt);
}
