shader_type spatial;
// Stiff net under the ruffles.
render_mode cull_disabled, specular_disabled, depth_draw_never;

// UV2.x runs from 0 at the seam to 1 at the hem.
void fragment() {
	vec2 mesh = vec2(UV.x + UV.y, UV.x - UV.y) * 212.0;
	vec2 fade = 1.0 - smoothstep(vec2(0.15), vec2(0.46), fwidth(mesh));
	// Average each diagonal separately as the net turns away.
	vec2 strand = 0.5 + 0.5 * cos(mesh * TAU);
	vec2 lace = mix(vec2(0.3125), strand * strand * strand, fade);
	float thread = lace.x + lace.y - lace.x * lace.y;
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	float edge = 1.0 - smoothstep(0.93, 1.0, UV2.x);
	float facing = smoothstep(0.0, 0.48, abs(dot(NORMAL, VIEW)));
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.45, 0.55), 0.32);
	ALPHA = (0.16 + 0.62 * thread) * mix(0.40, 1.0, facing) * edge;
	ALPHA *= mix(0.55, 1.0, open) * mix(0.14, 1.0, smoothstep(0.42, 0.62, UV2.x));
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.35;
}
