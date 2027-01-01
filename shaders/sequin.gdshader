shader_type spatial;
// Gold sequins and beads. UV2.x is 1 for a stone.
render_mode cull_disabled;
#include "cloth.gdshaderinc"

varying float stone;
varying float blur;

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	stone = UV2.x;
	float facing = abs(dot(NORMAL, VIEW));
	// A made-up room to reflect: warm lamps above, dark floor below.
	vec3 away = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.35, 0.75, away.y);
	float lamp = smoothstep(0.55, 0.95, away.y) * 0.5 + smoothstep(0.80, 0.97, dot(away, normalize(vec3(-0.5, 0.45, -0.7)))) * 0.9;
	vec3 dye = COLOR.rgb;
	vec3 metal = dye * mix(0.62, 1.05, sky) + vec3(1.0, 0.86, 0.58) * lamp * 0.65;
	vec3 gem = dye * (0.45 + 0.9 * pow(1.0 - facing, 2.0)) + dye * 0.5 * smoothstep(0.2, -0.6, away.y);
	ALBEDO = mix(metal, gem, stone) * mix(0.55, 1.0, open);
	vec3 spread = fwidth(NORMAL);
	blur = min(dot(spread, spread), 1.0);
	ROUGHNESS = 0.25;
	AO = mix(0.6, 1.0, open);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * (max(facing, 0.0) * 0.85 + 0.10);
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float sharp = mix(90.0, 14.0, blur);
	float shine = pow(h, sharp) * mix(5.1, 1.8, blur) + pow(h, 7.0) * 0.35;
	SPECULAR_LIGHT += lit * mix(vec3(1.0, 0.90, 0.66), vec3(1.0), stone) * shine * smoothstep(-0.05, 0.2, facing);
}
