shader_type spatial;
// Sculpted puppets. The third texture holds openness, roughness and fuzz.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float relief = 0.58;
uniform float halo = 0.34;
uniform float grain = 1.35;

// A few loose arcs over the dense felt. Taper both ends of each hair.
float curl(vec2 p, float bend) {
	float pixel = length(fwidth(p));
	vec2 cell = floor(p);
	vec2 seed = fract(vec2(dot(cell, vec2(0.7549, 0.5698)), dot(cell, vec2(0.4385, 0.8192))));
	vec2 q = fract(p) - 0.5 + (seed - 0.5) * 0.21;
	q.y += (seed.y - 0.5) * q.x + bend * 0.12;
	float radius = 0.19 + seed.x * 0.13;
	float arc = abs(length(q) - radius);
	float ends = smoothstep(0.0, 0.11, dot(q, seed - 0.5));
	float width = 0.018 + pixel * 0.45;
	return ends * (1.0 - smoothstep(0.0, width, arc)) * (1.0 - smoothstep(0.04, 0.12, pixel));
}

void fragment() {
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 base = texture(color_map, UV).rgb;
	// Soften the painted strands. Keep the print and the button holes sharp.
	float nap = smoothstep(0.52, 0.95, orm.b);
	vec3 soft = textureLod(color_map, UV, 2.35).rgb;
	float footprint = length(fwidth(UV)) * float(textureSize(color_map, 0).x);
	base = mix(base, min(soft, base), nap * 0.95 * (1.0 - smoothstep(2.5, 5.0, footprint)));

	// The red channel holds short curved fibers with their own mipmaps.
	vec2 wool = texture(fibers, UV * 3.7).rg;
	float fine = texture(fibers, UV * 7.8 + 0.35).r;
	float hair = wool.r - 0.5 + (fine - 0.5) * 0.8;
	base *= max(0.0, 1.0 + grain * orm.b * hair);
	base += (base * 0.24 + 0.095) * curl(UV * 80.0, wool.g - 0.5) * grain * nap;

	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	base += (base * 0.65 + 0.075) * rim * rim * rim * halo * orm.b;
	ALBEDO = base * mix(0.58, 1.0, orm.r);
	NORMAL_MAP = texture(normal_map, UV).rgb;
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
