shader_type spatial;
// Scalloped organza. Coverage comes from the crossed threads and curls.
// The gaps reveal the actual underskirt, even where several folds overlap.
render_mode cull_disabled, alpha_to_coverage;
#include "cloth.gdshaderinc"

varying vec3 run;
varying float metal;

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	float gold = smoothstep(0.12, 0.28, COLOR.g - COLOR.b);
	vec3 dye = redye(COLOR.rgb, mix(trim_dye, cloth_dye, gold), 0.84);
	run = along_cloth(VERTEX, NORMAL, UV);
	float turned = 1.0 - abs(dot(NORMAL, VIEW));
	float threads = weave(UV, 211.0, 0.16);
	float curl = texture(loops, UV * 1.45).r + 0.45 * texture(loops, UV.yx * 2.90 + 0.37).r - 0.725;
	float fine = texture(fibers, UV * 12.0).r;
	float yarn = smoothstep(-0.10, 0.17, curl);
	float cover = 0.02 + 0.66 * threads + 0.43 * yarn + 0.24 * turned;
	ALPHA = clamp(cover,0.02, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.415;
	metal = smoothstep(0.62, 0.85, fine) * open;
	vec3 filament = mix(dye, vec3(1.0, 0.80, 0.47), 0.68 * smoothstep(0.03, 0.24, curl));
	vec3 cloth = filament * (0.91 + 0.55 * curl + 0.09 * threads);
	ALBEDO = cloth * mix(vec3(0.79, 0.56, 0.48), vec3(1.0), open);
	ROUGHNESS = 0.47;
	AO = mix(0.78, 1.0, open);
	BACKLIGHT = ALBEDO * 0.68;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.24, 0.0) / 1.46 + BACKLIGHT * max(-facing, 0.0));
	vec3 half_way = normalize(LIGHT + VIEW);
	float across = dot(run, half_way);
	float face = max(dot(NORMAL, half_way), 0.0);
	float streak = face * face / (1.0 + 26.0 * across * across);
	float glint = pow(face, 9.0) * metal * 2.6;
	SPECULAR_LIGHT += lit * vec3(1.0, 0.86, 0.60) * (streak * 0.16 + glint) * smoothstep(-0.05, 0.25, facing);
}
