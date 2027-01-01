shader_type spatial;
// UV runs across and along the felt. UV2 holds luck and length.
render_mode diffuse_burley, specular_disabled, cull_disabled;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float flutter = 0.002;

void vertex() {
	float loose = UV.y * UV.y * UV2.y * 5.0;
	VERTEX += NORMAL * sin(TIME * 2.6 + UV2.x * 40.0 + UV.y * 2.0) * loose * flutter;
}

void fragment() {
	float x = UV.x - 0.5;
	float across = abs(x) * 2.0;
	vec2 uv = vec2(UV.x * 0.18, UV.y * UV2.y * 3.2) + UV2.x * 7.0;
	float wool = texture(fibers, uv).r;
	float nap = texture(fibers, uv * 1.92).r;
	float line = UV.y * 16.0 - across * (2.4 + 0.6 * UV.y);
	float barbs = cos(line * TAU) * (1.0 - smoothstep(0.18, 0.55, fwidth(line)));
	vec3 base = COLOR.rgb * (0.83 + 0.085 * barbs + (wool - 0.5) * 1.55 + (nap - 0.5));
	base += vec3(0.085, 0.07, 0.05) * smoothstep(0.55, 0.70, wool);

	// A pale rib with finer ones curving off it, needled into the wool.
	float thin = max(fwidth(x), 0.0012);
	float rib = 1.0 - smoothstep(0.012, 0.022 + thin, abs(x + 0.012 * sin(UV.y * 9.0 + UV2.x * 30.0)));
	float slope = UV.y * UV2.y * 46.0 - across * across * 1.1 - across * 0.9 + (wool - 0.5) * 0.9 + UV2.x * 5.0;
	float blur = fwidth(slope);
	float side = (1.0 - smoothstep(0.05, 0.10 + blur, abs(fract(slope) - 0.5))) * (1.0 - smoothstep(0.3, 0.7, blur));
	side *= smoothstep(0.98, 0.70, across) * smoothstep(0.35, 0.60, nap + 0.10);
	float ends = smoothstep(0.02, 0.10, UV.y) * smoothstep(0.98, 0.86, UV.y);
	base *= 1.0 - 0.20 * smoothstep(0.10, 0.02, abs(x));
	base = mix(base, mix(COLOR.rgb, vec3(1.0, 0.86, 0.62), 0.62), max(rib * 0.75, side * 0.26) * ends);
	ALBEDO = max(base, vec3(0.0)) * mix(0.44, 1.0, smoothstep(0.0, 0.56, UV.y));
	ROUGHNESS = 1.0;
}
