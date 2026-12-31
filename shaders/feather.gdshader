shader_type spatial;
// Feathers cut from felt: fine barbs, a stitched vein and a slow flutter.
// UV is across and along the feather. UV2.x is its own luck, UV2.y its length.
render_mode diffuse_burley, specular_disabled, cull_disabled;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float flutter = 0.010;

void vertex() {
	float loose = UV.y * UV.y * UV2.y * 5.0;
	VERTEX += NORMAL * sin(TIME * 2.6 + UV2.x * 40.0 + UV.y * 2.0) * loose * flutter;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float line = (UV.y * 26.0 - across * 5.0);
	float blur = clamp(fwidth(line) * 1.4, 0.0, 1.0);
	float barb = mix(sin(line * 6.283) * 0.5 + 0.5, 0.5, blur);
	vec3 wool = texture(fibers, UV * vec2(0.35, 1.1) + UV2.x * 7.0).rgb;
	float strand = smoothstep(0.62, 0.80, texture(fibers, UV * vec2(0.5, 1.6) + UV2.x * 3.0).g);
	float vein = 1.0 - smoothstep(0.02, 0.055, across - 0.01);
	vec3 base = COLOR.rgb * (0.86 + 0.20 * barb) * (1.0 + (wool.r - 0.5) * 0.5);
	base = mix(base, base * 1.25 + 0.10, strand * 0.35);
	base = mix(base, COLOR.rgb * 1.2 + 0.16, vein * 0.55 * (1.0 - smoothstep(0.75, 0.95, UV.y)));
	ALBEDO = base * mix(0.62, 1.0, smoothstep(0.0, 0.30, UV.y));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 0.95;
	BACKLIGHT = COLOR.rgb * 0.30;
}
