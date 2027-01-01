shader_type spatial;
// Small felt pieces: petals, cords and the sash. Gold felt is for her crown.
render_mode cull_disabled, specular_disabled;
#include "cloth.gdshaderinc"

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	float gold = smoothstep(0.16, 0.34, COLOR.g - COLOR.b);
	vec3 dye = mix(redye(COLOR.rgb, trim_dye, 0.74), COLOR.rgb, gold);
	float curl = texture(fibers, UV * 5.5).r - 0.5;
	float fine = texture(fibers, UV * 13.0 + 0.4).r - 0.5;
	vec3 wool = dye * (1.0 + 0.75 * curl + 0.55 * fine);
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	wool += (dye * 0.7 + 0.06) * rim * rim * rim * 0.45;
	ALBEDO = wool * mix(vec3(0.60, 0.44, 0.42), vec3(1.0), open);
	ROUGHNESS = 1.0;
	AO = mix(0.6, 1.0, open);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * max(facing + 0.2, 0.0) / 1.44;
}
