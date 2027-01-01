shader_type spatial;
// Wool on open mesh. Dense curls catch soft light, the spaces between
// them show the pink petticoat. All specular comes from the sewn trim.
render_mode cull_disabled, alpha_to_coverage, specular_disabled;
#include "cloth.gdshaderinc"

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	float gold = smoothstep(0.12, 0.28, COLOR.g - COLOR.b);
	vec3 dye = redye(COLOR.rgb, mix(trim_dye, cloth_dye, gold), 0.84);
	float turned = 1.0 - abs(dot(NORMAL, VIEW));
	float threads = weave(UV, 245.0, 0.13);
	float curl = texture(loops, UV * 1.75).r - 0.5;
	curl += 0.48 * (texture(loops, UV.yx * 3.35 + 0.37).r - 0.5);
	float wisps = texture(fibers, UV * 9.0).r - 0.5;
	float nap = smoothstep(-0.14, 0.20, curl + 0.24 * wisps);
	float cover = 0.064 + 0.46 * threads + 0.47 * nap + 0.11 * turned;
	ALPHA = clamp(cover, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.34;
	vec3 wool = dye * (0.94 + 0.21 * curl + 0.08 * wisps);
	vec3 silk = mix(dye, vec3(1.0, 0.71, 0.49), 0.56);
	wool = mix(wool, silk, 0.75 * smoothstep(0.08, 0.34, curl));
	ALBEDO = wool * mix(vec3(0.71, 0.46, 0.42), vec3(1.0), open);
	ROUGHNESS = 0.96;
	AO = mix(0.70, 1.0, open);
	BACKLIGHT = ALBEDO * 0.40;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.32, 0.0) / 1.66 + BACKLIGHT * max(-facing, 0.0));
}
