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

	// A row of round stitches in a shallow fold.
	float along = UV.y * UV2.y * 76.0;
	float width = max(fwidth(x), 0.001);
	float blur = max(fwidth(along), 0.001);
	float tip = max(abs(fract(along) - 0.5) - 0.22, 0.0);
	float dist = length(vec2(x * 48.0, tip * 7.0));
	float aa = max(0.16, width * 26.0 + blur * 2.0);
	float stitch = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, dist);
	stitch *= (1.0 - smoothstep(0.03, 0.09, width)) * (1.0 - smoothstep(0.22, 0.58, blur));
	float fold = (1.0 - smoothstep(0.0, 0.09, abs(x))) * (1.0 - smoothstep(0.8, 0.98, UV.y));
	fold *= 1.0 - smoothstep(0.06, 0.16, width);
	base *= 1.0 - fold * 0.34;
	base = mix(base, mix(COLOR.rgb, vec3(1.0, 0.82, 0.54), 0.46), stitch * fold);
	ALBEDO = max(base, vec3(0.0)) * mix(0.44, 1.0, smoothstep(0.0, 0.56, UV.y));
	ROUGHNESS = 1.0;
}
