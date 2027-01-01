shader_type spatial;
// The packed net under it, painted so that it stays solid.
render_mode cull_disabled, specular_disabled;
#include "cloth.gdshaderinc"

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 dye = redye(COLOR.rgb, trim_dye, 0.75);
	float threads = weave(UV + 0.003, 165.0, 0.20);
	float hem = smoothstep(0.978, 0.985, UV2.x);
	vec3 deep = dye * vec3(0.80, 0.68, 0.70);
	ALBEDO = mix(deep, dye * 1.08, max(threads, hem)) * mix(vec3(0.66, 0.50, 0.52), vec3(1.0), open) * (1.0 + 0.16 * hem);
	ROUGHNESS = 1.0;
	AO = mix(0.6, 1.0, open);
	BACKLIGHT = ALBEDO * 0.25 * open;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.25, 0.0) / 1.5 + BACKLIGHT * max(-facing, 0.0));
}
