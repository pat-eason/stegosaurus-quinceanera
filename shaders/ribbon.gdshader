shader_type spatial;
// Satin. Light runs in bands across the folds, and the edges are stitched.
// UV.y crosses the ribbon from 0 to 1. UV2.x is the width in meters, or 0 for
// plain satin.
render_mode cull_disabled;
#include "cloth.gdshaderinc"

varying vec3 run;
varying float sheen;

void fragment() {
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 dye = redye(COLOR.rgb, trim_dye, 0.84);
	float gold = smoothstep(0.10, 0.25, COLOR.r - COLOR.b) * step(COLOR.b, 0.15); // The sole keeps its color.
	dye = mix(dye, COLOR.rgb, gold);
	run = along_cloth(VERTEX, NORMAL, UV);
	float wide = UV2.x;
	// Narrow tape needs a finer stitched edge and a lighter shadow.
	float tape = step(0.001, wide) * (1.0 - smoothstep(0.04, 0.065, wide));
	open = mix(open, 1.0, tape * 0.38);
	float warp = texture(fibers, vec2(UV.x * 1.5, UV.y * max(wide, 0.05) * 30.0)).r - 0.5;
	warp *= wide > 0.0 ? smoothstep(0.02, 0.07, wide) : 1.0;
	vec3 cloth = dye * (1.0 + 0.12 * warp);
	if (wide > 0.0) {
		float border = (0.5 - abs(UV.y - 0.5)) * wide * (1.0 + 1.45 * tape);
		float blur = fwidth(border);
		float line = 1.0 - smoothstep(0.0010, 0.0018 + blur, abs(border - 0.0055));
		float dash = smoothstep(0.24, 0.32, abs(fract(UV.x * 130.0) - 0.5));
		float fade = 1.0 - smoothstep(0.30, 0.85, fwidth(UV.x * 130.0));
		cloth *= 1.0 - 0.20 * line * fade;
		cloth = mix(cloth, dye * 1.40 + 0.09, line * dash * fade * 0.8);
		cloth *= mix(0.80, 1.0, smoothstep(0.0, 0.002 + blur, border));
	}
	ALBEDO = cloth * mix(vec3(0.62, 0.42, 0.45), vec3(1.0), open);
	sheen = open * (1.0 + warp) * (1.0 - gold);
	ROUGHNESS = 0.35;
	AO = mix(0.65, 1.0, open);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lit * max(facing + 0.08, 0.0) / 1.17;
	vec3 half_way = normalize(LIGHT + VIEW);
	float across = dot(run, half_way);
	float face = max(dot(NORMAL, half_way), 0.0);
	// A tight band inside a broad one, as on real satin.
	float band = 0.38 / (1.0 + 53.0 * across * across) + 0.25 / (1.0 + 8.0 * across * across);
	SPECULAR_LIGHT += lit * vec3(1.0, 0.93, 0.88) * sheen * band * pow(face, 4.0) * 1.16 * smoothstep(-0.1, 0.3, facing);
}
