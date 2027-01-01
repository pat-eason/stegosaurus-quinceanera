shader_type spatial;
// Satin and ribbon. COLOR is the dye, COLOR.a how open the back is.
// UV runs along and down the cloth in meters. UV2.x is 1 for matte ribbon,
// UV2.y how open the front is.
render_mode cull_disabled;
#include "res://shaders/touch.gdshaderinc"

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;

// The dress-up room can dye gold cloth and pink trimmings another color.
uniform bool dyed = false;
uniform vec3 cloth_dye : source_color;
uniform vec3 trim_dye : source_color;

varying vec3 across;
varying vec3 sheen;
varying float gather;
varying float cool;
varying float contrast;

void vertex() {
	// The lining grows from a small ring to a wide hem.
	float lining = 1.0 - smoothstep(0.05, 0.25, abs(UV2.x - 0.6));
	gather = 0.0;
	if (lining > 0.0) {
		float turn = UV.x / (0.82 + 2.36 * UV.y);
		gather = lining * sin(TAU * turn * 16.0 + 0.6 * sin(TAU * turn * 5.0));
	}
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	NORMAL = dented(NORMAL, VERTEX, VIEW_MATRIX, INV_VIEW_MATRIX);
	float ribbon = smoothstep(0.7, 1.0, UV2.x);
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	// Follow a row of cloth around each fold.
	vec3 dx = dFdx(VERTEX) * 32.0;
	vec3 dy = dFdy(VERTEX) * 32.0;
	vec3 row = (dx * dFdy(UV.y) - dy * dFdx(UV.y)) * 32.0;
	// Fitted panels have more rows per meter than hanging silk.
	float drop = length(cross(dx, dy)) / max(length(row), 0.00001);
	float loose = smoothstep(0.32, 0.75, drop);
	row -= NORMAL * dot(row, NORMAL);
	across = row * inversesqrt(max(dot(row, row), 1e-8));
	NORMAL = normalize(NORMAL + across * gather * 0.40);

	vec3 dye = COLOR.rgb;
	if (dyed) {
		float shade = clamp(max(dye.r, dye.g) / 0.76, 0.0, 1.15);
		float gold = (dye.g - dye.b) / max(dye.r, 0.001);
		dye = gold < 0.05 ? trim_dye * shade : (gold > 0.25 ? cloth_dye * shade : dye);
	}
	float rose = smoothstep(0.0, 0.05, dye.b - dye.g) * smoothstep(0.0, 0.3, dye.r - dye.b);
	float berry = rose * (1.0 - smoothstep(0.03, 0.18, dye.g));
	float ivory = smoothstep(0.16, 0.42, dye.b) * smoothstep(0.0, 0.10, dye.g - dye.b);
	cool = smoothstep(0.02, 0.15, dye.b - dye.r);
	vec3 cloth = dye * (1.0 + 0.18 * rose);
	cloth.g += mix(0.014, 0.002, loose) * berry;
	cloth += vec3(0.007, 0.012, 0.058) * cool;
	cloth *= mix(vec3(1.0), vec3(1.16, 1.04, 0.98), ivory);
	vec3 shade = mix(vec3(0.25), vec3(0.82, 0.62, 0.45), ivory);
	cloth *= mix(shade, vec3(1.0), open);
	// More dye shows through in the valleys between the bright folds.
	contrast = berry * loose * (1.0 - ribbon);
	cloth *= mix(vec3(1.0), vec3(0.84, 1.0, 0.75), berry * loose);
	// Fitted cloth has no deep folds, so its color is the skirt's average.
	cloth += vec3(0.05, 0.022, 0.05) * berry * (1.0 - loose);
	cloth *= mix(1.0, 0.62, contrast);

	// A few long curls among the shorter fibers.
	vec2 cloth_uv = UV * vec2(1.0, mix(1.0, 0.16, ribbon));
	float curl = texture(fibers, cloth_uv * 1.65).r - 0.52;
	float fine = texture(fibers, cloth_uv * 4.6 + 0.23).r - 0.52;
	float nap = (curl * 0.92 + fine * 0.78) * (1.0 - 0.42 * ivory);
	float thread = max(0.5, 1.0 + nap + fine * ribbon * 1.6);
	cloth += (dye * 0.15 + 0.27) * max(curl - 0.065, 0.0) * (1.0 - ivory);

	vec3 silk = dye * 0.58 + 0.046 + berry * vec3(2.30, 0.27, 0.57);
	silk *= mix(0.30, 0.86, loose) * (1.0 - 0.63 * ivory);
	silk *= mix(1.0, open, contrast);

	float along = UV.x * 65.0;
	float step_width = fwidth(along);
	float width = fwidth(UV.y);
	if (ribbon > 0.0) {
		// Pale running stitches along both edges.
		float wheat = smoothstep(0.04, 0.25, dye.g - dye.b);
		vec3 tape = dye * vec3(1.16, 1.13, 1.05) + vec3(0.016, 0.013, 0.016);
		tape += wheat * vec3(0.20, 0.14, 0.20);
		tape *= mix(0.38, 1.0, open);
		tape += smoothstep(0.10, 0.21, fine) * (tape * 0.25 + 0.08);
		float border = abs(abs(UV.y - 0.5) - 0.43);
		float trim = 1.0 - smoothstep(0.006, 0.023 + width * 0.5, border);
		float stitch = 1.0 - smoothstep(0.21, 0.39, abs(fract(along) - 0.5));
		stitch = mix(0.60, stitch, 1.0 - smoothstep(0.15, 0.45, step_width));
		tape += (tape * 0.65 + 0.19) * trim * stitch * (1.0 - smoothstep(0.035, 0.12, width));
		cloth = mix(cloth, tape, ribbon);
		silk = mix(silk, dye * 0.12 + 0.05, ribbon);
	}
	ALBEDO = cloth * thread * (1.0 + 0.17 * gather);
	sheen = silk * open * thread;
	sheen *= 1.0 - 0.68 * smoothstep(0.12, 0.72, length(fwidth(NORMAL)));
	ROUGHNESS = mix(0.72, 0.93, ribbon);
	SPECULAR = 0.12;
	AO = mix(0.52 + 0.34 * ivory, 1.0, open);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 light = LIGHT_COLOR * (ATTENUATION / PI);
	// A little scattered light keeps cool dyes visible under warm lamps.
	light = mix(light, vec3(dot(light, vec3(0.33))), 0.48 * cool);
	float lit = max(nl, 0.0);
	DIFFUSE_LIGHT += light * (0.05 + mix(0.92 * lit, lit * lit, contrast));
	// A soft band of light with a bright center down the fold.
	vec3 half_way = normalize(VIEW + LIGHT);
	float tilt = dot(across, half_way);
	float facing = clamp(dot(NORMAL, half_way), 0.0, 1.0);
	float band = 1.0 / (1.0 + 29.0 * tilt * tilt);
	float silk = facing * facing * facing * band * (0.16 + 0.34 * contrast + 1.30 * band);
	SPECULAR_LIGHT += light * sheen * SPECULAR_AMOUNT * silk * smoothstep(-0.14, 0.42, nl);
}
