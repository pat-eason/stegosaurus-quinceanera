shader_type spatial;
// Gold cord and beads. UV2.x is 1 for a stone, UV2.y how open the spot is.

varying vec3 glint;
varying float blur;

void fragment() {
	float stone = UV2.x;
	float open = UV2.y;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 gold = COLOR.rgb * vec3(1.08, 0.96, 1.12) + vec3(0.065, 0.035, 0.02);
	vec3 ruby = COLOR.rgb * (0.51 + 0.84 * edge);
	ALBEDO = mix(gold, ruby, stone) * mix(0.58, 1.0, open);
	glint = mix(vec3(1.0, 0.77, 0.39), vec3(0.90, 0.53, 0.59), stone) * open;
	// Let the small reflections merge into the brushed band at a distance.
	vec3 spread = fwidth(NORMAL);
	blur = min(dot(spread, spread), 1.0);
	ROUGHNESS = mix(0.43, 0.28, stone) + 0.28 * blur;
	AO = mix(0.65, 1.0, open);
	EMISSION = COLOR.rgb * stone * (0.085 + 0.38 * facing * edge);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 light = LIGHT_COLOR * (ATTENUATION / PI);
	DIFFUSE_LIGHT += light * (0.057 + 0.72 * max(nl, 0.0));
	float h = clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0);
	float slope = 1.0 - h * h;
	float polish = 1.0 / (1.0 + 14.0 * slope);
	float spark = 1.0 / (1.0 + 120.0 * slope + 10.0 * blur);
	float band = mix(1.3, 0.21, UV2.x) * polish * polish;
	float shine = (band + 4.5 * spark * spark) * smoothstep(-0.1, 0.3, nl);
	SPECULAR_LIGHT += light * glint * SPECULAR_AMOUNT * shine;
}
