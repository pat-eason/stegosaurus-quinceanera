shader_type spatial;
// Sculpted puppets. The third texture holds openness, roughness and fuzz.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float relief = 0.9;
uniform float halo = 0.34;
uniform float grain = 0.8;
// Pink on her cheeks. The places are painted in the vertices.
uniform float blush = 0.0;
// Ambient shadow inside the two felt folds between the brows.
uniform float furrow = 0.0;
// Blend in wool laid over the gathered mouth.
uniform float pout = 0.0;
uniform float purse = 0.0;

void fragment() {
	vec3 orm = texture(orm_map, UV).rgb;
	float gather = purse * COLOR.b;
	vec3 base = texture(color_map, UV).rgb;
	// The red channel holds short curved fibers with their own mipmaps.
	vec2 wool = texture(fibers, UV * 3.7).rg;
	float fine = texture(fibers, UV * 7.8 + 0.35).r;
	float hair = wool.r - 0.5 + (fine - 0.5) * 0.8;
	vec3 bump = texture(normal_map, UV).rgb;
	if (purse > 0.0) {
		orm = mix(orm, texture(orm_map, UV2).rgb, gather);
		base = mix(base, texture(color_map, UV2).rgb, gather);
		bump = mix(bump, texture(normal_map, UV2).rgb, gather);
		float nap = texture(fibers, UV2 * 3.7).r - 0.5;
		nap += (texture(fibers, UV2 * 7.8 + 0.35).r - 0.5) * 0.8;
		hair = mix(hair, nap, gather);
	}
	base *= max(0.0, 1.0 + grain * orm.b * hair);

	base = mix(base, base * vec3(1.6, 0.55, 0.62) + vec3(0.30, 0.03, 0.05), smoothstep(0.05, 0.75, COLOR.r) * blush * 0.9);

	float lip = 1.0 - COLOR.a;
	float roll = smoothstep(0.0, 0.24, lip) * pout;
	orm.r = mix(orm.r, 1.0, 0.73 * roll);
	base *= 1.0 + 0.20 * roll;
	vec3 inner = vec3(0.74, 0.19, 0.18) * (0.87 + 0.25 * hair + 0.3 * base.r);
	base = mix(base, inner, pout * smoothstep(0.32, 0.84, lip));
	base *= 1.0 - furrow * 0.55 * smoothstep(0.04, 0.86, COLOR.g);

	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	base += (base * 0.65 + 0.075) * rim * rim * rim * halo * orm.b;
	ALBEDO = base * mix(0.58, 1.0, orm.r);
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = orm.g;
	SPECULAR = mix(0.5, 0.08, orm.b);
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.56;
}

// Wrap diffuse light around cloth. Only the polished buttons need a glint.
void light() {
	float wrap = 0.18 * ROUGHNESS;
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += max(facing + wrap, 0.0) / ((1.0 + wrap) * (1.0 + wrap)) * lit;
	if (ROUGHNESS < 0.6) {
		float shine = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += pow(shine, 48.0) * (0.6 - ROUGHNESS) * SPECULAR_AMOUNT * lit;
	}
}
