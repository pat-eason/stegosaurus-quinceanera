shader_type spatial;
// Printed cotton for the birthday girls: hand-dabbed dots, a sewn-in belly and
// patches with stitched edges. Only for parts that have been joined, because it
// reads where each point sat before the bones moved it.
render_mode diffuse_burley, specular_disabled;
#include "res://shaders/touch.gdshaderinc"

uniform vec3 color : source_color = vec3(0.3, 0.4, 0.85);
uniform vec3 dot_color : source_color = vec3(0.95, 0.95, 0.9);
uniform float dot_size = 0.0; // Share of a cell. 0 is plain cloth.
uniform float dot_scale = 14.0;
uniform vec3 thread_color : source_color = vec3(0.96, 0.91, 0.78);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
// The rest needs UV.x around the part (0.5 is the front) and UV.y along it.
uniform bool sewn = false;
uniform float around = 0.6; // How far one turn is, in meters.
uniform float along = 1.0; // How far one UV.y is, in meters.
uniform float folds = 0.0; // Slouchy creases, this many to a meter.
uniform vec3 scrap : source_color = vec3(1.0);
uniform vec3 scrap_accent : source_color = vec3(0.4, 0.55, 0.9);
uniform vec3 scrap_accent_2 : source_color = vec3(1.0, 0.7, 0.2);
// Each patch is left, top, right, bottom in UV, and the print it is cut from:
// 1 gingham, 2 flowers, 3 dots, 4 plain. A kind of 0 leaves it out.
uniform vec4 patches[5];
uniform int prints[5];

varying vec3 rest_pos;
varying vec3 rest_normal;

void vertex() {
	rest_pos = CUSTOM0.xyz;
	rest_normal = CUSTOM1.xyz;
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

float woven(float u) {
	float blur = max(fwidth(u), 0.001);
	float stripe = 1.0 - smoothstep(0.25 - blur, 0.25 + blur, abs(fract(u) - 0.5));
	return mix(stripe, 0.5, smoothstep(0.25, 0.75, blur));
}

vec3 flowers(vec2 p) {
	vec2 cell = floor(p);
	vec2 q = fract(p) - 0.5;
	float turn = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	q += (vec2(turn, fract(turn * 7.0)) - 0.5) * 0.28;
	float r = length(q);
	float petals = 0.29 + 0.08 * cos(atan(q.y, q.x) * 5.0 + turn * 6.28);
	float soft = max(fwidth(p.x) * 0.7, 0.02);
	vec3 petal = turn > 0.6 ? scrap_accent_2 : scrap_accent;
	vec3 heart = turn > 0.6 ? scrap_accent : scrap_accent_2;
	vec3 c = mix(scrap, petal, 1.0 - smoothstep(petals - soft, petals + soft, r));
	vec2 leaf = abs(fract(p + 0.5) - 0.5);
	c = mix(c, vec3(0.32, 0.52, 0.22), (1.0 - smoothstep(0.07, 0.10, length(leaf * vec2(1.0, 1.7)))) * 0.8);
	return mix(c, heart, 1.0 - smoothstep(0.09, 0.09 + soft * 1.5, r));
}

// Little balls of paint hang in space and mark the cloth wherever it meets them.
vec3 dabbed(vec3 ground, vec3 paint) {
	vec3 p = rest_pos * dot_scale;
	vec3 cell = floor(p);
	vec3 luck = fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)), dot(cell, vec3(269.5, 183.3, 246.1)), dot(cell, vec3(113.5, 271.9, 124.6)))) * 43758.5);
	float away = length(fract(p) - 0.5 - (luck - 0.5) * (0.98 - 2.0 * dot_size));
	float blur = max(length(fwidth(p)) * 0.6, 0.02);
	return mix(ground, paint, 1.0 - smoothstep(dot_size - blur, dot_size + blur * 0.4, away));
}

// A rounded stitch that dents the cloth around it.
vec3 stitch(vec3 cloth, float across, float run) {
	float half_width = 0.0065;
	float soft = max(fwidth(across), 0.00005) / half_width;
	float tip = max(abs(fract(run) - 0.5) - 0.22, 0.0) * 8.0;
	float d = length(vec2(across / half_width, tip));
	float aa = clamp(0.6 * max(soft, 4.0 * fwidth(run)), 0.12, 1.0);
	float thread = clamp(0.5 + (1.0 - d) * 0.5 / aa, 0.0, 1.0);
	vec3 dented = cloth * (1.0 - 0.36 * clamp(2.0 - d, 0.0, 1.0));
	return mix(mix(dented, thread_color * (1.1 - 0.25 * d), thread), cloth, smoothstep(1.6, 3.6, soft));
}

void fragment() {
	NORMAL = dented(NORMAL, VERTEX, VIEW_MATRIX, INV_VIEW_MATRIX);
	vec3 w = rest_normal * rest_normal;
	w *= w;
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 wool = texture(fibers, rest_pos.zy * 1.9).rgb * w.x + texture(fibers, rest_pos.xz * 1.9).rgb * w.y + texture(fibers, rest_pos.xy * 1.9).rgb * w.z;
	vec3 base = color;
	if (dot_size > 0.0) base = dabbed(base, dot_color);
	if (sewn) {
		vec2 here = vec2(UV.x * around, UV.y * along);
		for (int i = 0; i < 5; i++) {
			if (prints[i] == 0) continue;
			vec4 edge = patches[i];
			vec2 to_side = vec2(min(UV.x - edge.x, edge.z - UV.x) * around, min(UV.y - edge.y, edge.w - UV.y) * along);
			float inside = min(to_side.x, to_side.y);
			if (inside > -0.02) {
				vec3 cloth = scrap;
				if (prints[i] == 1) cloth = mix(mix(scrap, scrap_accent, woven(here.x * 26.0) * 0.55), scrap_accent, woven(here.y * 26.0) * 0.5);
				else if (prints[i] == 2) cloth = flowers(here * 17.0);
				else if (prints[i] == 3) cloth = dabbed(color * 0.8, dot_color);
				base = mix(base, cloth, step(0.0, inside));
				base = stitch(base, inside, (to_side.x < to_side.y ? here.y : here.x) * 30.0);
			}
		}
		// One long seam closes the back.
		base = stitch(base, min(UV.x, 1.0 - UV.x) * around, here.y * 26.0);
		if (folds > 0.0) {
			float fold = sin(here.y * folds * 6.283 + 1.7 * sin(UV.x * 6.283 + here.y * 8.0) + wool.b * 2.0);
			base *= 1.0 + 0.07 * fold - 0.20 * smoothstep(0.62, 1.0, -fold);
		}
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = base * (0.99 + (wool.r - 0.5) * 0.62 + (wool.g - 0.5) * 0.24) * (1.0 + rim * 0.22);
	ROUGHNESS = 1.0;
}
