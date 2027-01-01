shader_type spatial;
// The loose top layer of the net ruffles: real holes, and a rolled hem.
// UV2.x runs from 0 at the seam to 1 at the hem.
render_mode cull_disabled, specular_disabled, depth_draw_always;
#include "cloth.gdshaderinc"

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 dye = redye(COLOR.rgb, trim_dye, 0.75);
	float threads = weave(UV, 165.0, 0.17);
	float hem = smoothstep(0.962, 0.972, UV2.x);
	// Net seen edge on is denser.
	float turned = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = dye * mix(vec3(0.62, 0.48, 0.50), vec3(1.0), open) * (1.0 + 0.22 * hem);
	ALPHA = mix(mix(threads, 1.0, turned * turned * 0.55), 0.92, hem) * smoothstep(0.02, 0.25, UV2.x);
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.45 * open;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.25, 0.0) / 1.5 + BACKLIGHT * max(-facing, 0.0));
}
