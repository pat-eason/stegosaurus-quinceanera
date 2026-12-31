shader_type spatial;
// Stiff net under the ruffles.
render_mode diffuse_burley, cull_disabled, specular_disabled, depth_draw_always;

void fragment() {
	vec2 p = UV * vec2(230.0, 230.0);
	vec2 net = abs(fract(vec2(p.x + p.y, p.x - p.y)) - 0.5);
	float blur = clamp(max(fwidth(p.x), fwidth(p.y)), 0.0, 1.0);
	float thread = mix(smoothstep(0.30, 0.42, max(net.x, net.y)), 0.5, smoothstep(0.3, 0.9, blur));
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	ALBEDO = COLOR.rgb * mix(0.65, 1.12, UV2.y);
	ALPHA = clamp(mix(0.34, 0.78, thread) + edge * 0.25, 0.0, 0.92);
	ROUGHNESS = 1.0;
	BACKLIGHT = COLOR.rgb * 0.35;
}
