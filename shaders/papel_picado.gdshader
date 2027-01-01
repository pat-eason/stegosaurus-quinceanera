shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/touch.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.4, 0.5);
uniform bool hearts = false;

void vertex() {
	// Felt.merge has already turned each flag to face into the room.
	float phase = dot(VERTEX.xz, vec2(3.0)) + TIME * 1.6;
	float pleat = abs(UV.x - 0.5) * 0.06 - 0.015;
	VERTEX += NORMAL * UV.y * (pleat + sin(phase) * 0.015);
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	// Fold the paper in eighths to cut eight teardrop petals in one snip.
	vec2 p = abs((UV - vec2(0.5, 0.465)) * vec2(1.38, 1.0));
	vec2 petal = vec2(max(p.x, p.y), min(p.x, p.y));
	if (petal.y > petal.x * 0.4142) {
		petal = vec2(petal.x + petal.y, petal.x - petal.y) * 0.7071;
	}
	vec2 oval = (petal - vec2(0.185, 0.0)) * vec2(9.0, 17.0);
	bool hole = dot(oval, oval) < 1.0 || dot(p, p) < 0.0025;
	if (hearts) {
		vec2 lobe = vec2(p.x - 0.15, UV.y - 0.385);
		hole = dot(lobe, lobe) < 0.0272 || (lobe.y > 0.0 && p.x + max(lobe.y, 0.116) < 0.383);
	}
	// Diamond sprays to either side, with a punched scallop under each fold.
	vec2 leaf = abs(p - vec2(0.49, 0.117));
	hole = hole || leaf.x + leaf.y * 1.15 < 0.093;
	float scallop = fract(UV.x * 5.0) - 0.5;
	vec2 punch = vec2(scallop * 0.275, UV.y - 0.852);
	hole = hole || dot(punch, punch) < 0.00175;
	hole = hole || UV.y > 1.0 - 0.46 * scallop * scallop;
	hole = hole || abs(fract(UV.x * 7.0) - 0.5) + abs(UV.y - 0.105) * 5.0 < 0.23;
	if (hole) {
		discard;
	}
	float fold = 0.82 + 0.18 * UV.x + 0.22 * step(0.5, UV.x);
	float hem = 1.0 - 0.24 * step(UV.y, 0.052);
	ALBEDO = color * fold * hem;
	BACKLIGHT = color * 0.35;
	ROUGHNESS = 1.0;
}
