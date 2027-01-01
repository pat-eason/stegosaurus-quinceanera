shader_type spatial;
// Sheer gold over pink. The dye already holds the pink that shows through.
// Short metal fibers in it catch the light a few at a time.
render_mode cull_disabled;
#include "cloth.gdshaderinc"

varying vec3 run;
varying float metal;

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 dye = redye(COLOR.rgb, cloth_dye, 0.78);
	run = along_cloth(VERTEX, NORMAL, UV);
	float fleck = texture(fibers, UV * 9.0).r;
	float fine = texture(fibers, UV * 23.0 + 0.3).r;
	float slub = texture(fibers, vec2(UV.x * 2.0, UV.y * 16.0)).r - 0.5;
	// Cloth seen edge on is thicker, so it goes deeper gold.
	float turned = 1.0 - abs(dot(NORMAL, VIEW));
	float gold = smoothstep(0.12, 0.35, dye.g - dye.b);
	vec3 cloth = dye * mix(vec3(1.06, 1.04, 1.10), mix(vec3(0.95, 0.88, 0.90), vec3(0.94, 0.84, 0.62), gold), turned);
	// Curly fibers lie in it. Between them the pink shows.
	float curl = texture(loops, UV * 2.2).r + 0.5 * texture(loops, UV.yx * 3.1 + 0.37).r - 0.75;
	cloth = mix(cloth, cloth * vec3(0.98, 0.74, 0.92), smoothstep(0.05, -0.28, curl));
	cloth *= 1.0 + 1.5 * curl + 0.25 * slub;
	metal = smoothstep(0.58, 0.80, fleck) + 0.7 * smoothstep(0.60, 0.80, fine);
	cloth += (dye * 0.35 + 0.03) * metal;
	ALBEDO = cloth * mix(vec3(0.52, 0.36, 0.28), vec3(1.0), open);
	metal *= open;
	ROUGHNESS = 0.55;
	AO = mix(0.6, 1.0, open);
	BACKLIGHT = ALBEDO * 0.50 * open;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing + 0.15, 0.0) / 1.3 + BACKLIGHT * max(-facing, 0.0));
	vec3 half_way = normalize(LIGHT + VIEW);
	float across = dot(run, half_way);
	float face = max(dot(NORMAL, half_way), 0.0);
	float streak = face * face / (1.0 + 26.0 * across * across);
	float glint = pow(face, 9.0) * metal * 2.6;
	SPECULAR_LIGHT += lit * vec3(1.0, 0.86, 0.60) * (streak * 0.16 + glint) * smoothstep(-0.05, 0.25, facing);
}
