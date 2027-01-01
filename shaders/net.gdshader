shader_type spatial;
// Square net, with a raw cut hem. Every fold has its own weave, so one
// open layer shows the set and several layers build up a deeper pink.
render_mode cull_disabled, specular_disabled;
#include "cloth.gdshaderinc"

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 dye = redye(COLOR.rgb, trim_dye, 0.75);
	float threads = weave(UV, 234.0, 0.102);
	float turned = 1.0 - abs(dot(NORMAL, VIEW));
	float edge = smoothstep(0.989, 0.998, UV2.x);
	float lightness = smoothstep(0.50, 1.0, UV2.x);
	ALBEDO = dye * mix(vec3(0.61, 0.46, 0.48), vec3(1.0), open);
	ALBEDO += (vec3(0.086, 0.063, 0.060) * lightness + edge * 0.04);
	ALPHA = mix(threads * 0.94, 0.80, turned * turned * 0.63);
	ALPHA = mix(ALPHA, 0.77, edge) * smoothstep(0.0, 0.12, UV2.x);
	ROUGHNESS = 0.84;
	BACKLIGHT = ALBEDO * 0.55;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.25, 0.0) / 1.5 + BACKLIGHT * max(-facing, 0.0));
}
