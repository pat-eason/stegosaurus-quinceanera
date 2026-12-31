shader_type spatial;
// Sculpted puppets: painted, baked cloth with a soft halo of wool.
// Made by art/workshop.py. The third texture holds openness, roughness, fuzz.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float relief = 1.0;
uniform float halo = 0.35;
uniform float grain = 0.22;

void fragment() {
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 wool = texture(fibers, UV * 9.0).rgb;
	vec3 base = texture(color_map, UV).rgb * (1.0 + (wool.r - 0.5) * grain * orm.b);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * orm.b;
	ALBEDO = mix(base * mix(0.72, 1.0, orm.r), base * 1.25 + 0.05, rim * halo);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = orm.g;
	SPECULAR = mix(0.5, 0.12, orm.b);
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.45;
}

// Light wraps a little way round, because wool lets it through.
void light() {
	float wrap = 0.28 * (1.0 - SPECULAR_AMOUNT);
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((facing + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 half_way = normalize(LIGHT + VIEW);
	float gloss = 2.0 / max(pow(ROUGHNESS, 4.0), 0.002) - 2.0;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, half_way), 0.0), gloss) * (gloss + 2.0) / 8.0 * SPECULAR_AMOUNT * 0.12 * max(facing, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
