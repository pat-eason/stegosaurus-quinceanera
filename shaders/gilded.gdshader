shader_type spatial;
// Gold cord and beads. UV2.x is 1 for a stone, UV2.y how open the spot is.

varying vec3 glint;
varying float blur;
varying float cool;

void fragment() {
	float stone = UV2.x;
	float open = UV2.y;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = 1.0 - facing;
	vec3 dye = COLOR.rgb;
	float gold = smoothstep(0.18, 0.41, dye.g - dye.b);
	cool = smoothstep(0.0, 0.07, dye.b - dye.r);
	vec3 metal = dye * mix(vec3(1.0), vec3(0.88, 1.05, 1.30), cool);
	metal += gold * vec3(0.18, 0.065, 0.065);
	vec3 gem = dye * (0.58 + 0.85 * edge);
	ALBEDO = mix(metal, gem, stone) * mix(0.58, 1.0, open);
	glint = mix(vec3(1.0), vec3(1.0, 0.89, 0.66), gold) * open * (0.78 + 0.67 * gold);
	// Let the small reflections merge into the brushed band at a distance.
	vec3 spread = fwidth(NORMAL);
	blur = min(dot(spread, spread), 1.0);
	ROUGHNESS = mix(0.43, 0.28, stone) + 0.28 * blur;
	AO = mix(0.65, 1.0, open);
	float glow = smoothstep(0.72, 0.98, dye.r) * smoothstep(0.24, 0.36, dye.r - dye.b);
	EMISSION = dye * stone * (0.085 + 0.38 * facing * edge + 0.75 * glow);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 light = LIGHT_COLOR * (ATTENUATION / PI);
	light = mix(light, vec3(dot(light, vec3(0.33))), 0.58 * cool);
	DIFFUSE_LIGHT += light * (0.065 + 0.82 * max(nl, 0.0));
	float h = clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0);
	float slope = 1.0 - h * h;
	float polish = 1.0 / (1.0 + 6.0 * slope);
	float spark = 1.0 / (1.0 + 95.0 * slope + 10.0 * blur);
	float band = mix(1.45, 0.25, UV2.x) * polish * polish;
	// A brushed reflection on the side turned to the light.
	band += 0.26 * smoothstep(0.72, 1.0, nl) * (1.0 - UV2.x);
	float shine = (band + 4.5 * spark * spark) * smoothstep(-0.1, 0.3, nl);
	SPECULAR_LIGHT += light * glint * SPECULAR_AMOUNT * shine;
}
