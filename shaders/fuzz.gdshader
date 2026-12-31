shader_type spatial;
// One shell of loose wool over a sculpted puppet. Each strand gets thinner and
// wanders sideways as the shells go out.
render_mode diffuse_burley, specular_disabled;

uniform sampler2D color_map : source_color, filter_linear_mipmap;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap;
uniform float layer = 0.5;
uniform float long = 0.0048;
uniform float density = 620.0;

void vertex() {
	VERTEX += NORMAL * layer * long;
}

void fragment() {
	vec3 orm = texture(orm_map, UV).rgb;
	vec2 wander = vec2(sin(UV.y * 190.0 + UV.x * 60.0), cos(UV.x * 170.0 - UV.y * 80.0)) * layer * 1.6;
	vec2 p = UV * density + wander;
	vec2 cell = floor(p);
	float luck = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float reach = luck * luck * 1.15;
	float far = length(fract(p) - 0.5);
	// Strands smaller than a pixel would only shimmer.
	if (orm.b < 0.5 || reach < layer || far > 0.46 * (1.15 - layer / max(reach, 0.01)) || fwidth(p.x) + fwidth(p.y) > 2.6) discard;
	ALBEDO = texture(color_map, UV).rgb * (1.05 + 0.45 * layer) + 0.02;
	ROUGHNESS = 1.0;
	AO = mix(orm.r, 1.0, layer * 0.5);
	AO_LIGHT_AFFECT = 0.4;
}
