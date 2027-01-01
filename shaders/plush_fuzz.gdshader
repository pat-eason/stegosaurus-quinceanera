shader_type spatial;
// Loose curls standing off a prop's felt, drawn as thin shells. Only felt has them.
render_mode blend_mix, depth_draw_never, specular_disabled, shadows_disabled;
#include "res://shaders/touch.gdshaderinc"
#include "res://shaders/plush.gdshaderinc"

uniform float layer = 0.5;
uniform float long = 0.0070;

varying vec3 at;
varying vec3 out_way;
varying vec3 dye;

void vertex() {
	vec4 which = dyes[int(UV2.x + 0.5)];
	dye = which.rgb;
	at = VERTEX;
	out_way = NORMAL;
	VERTEX += NORMAL * layer * long;
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
	if (int(which.a + 0.5) != CURLY) VERTEX = vec3(0.0); // Nothing to draw.
}

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float curl = curls(at, sides(out_way), 1.55).r;
	float stands = smoothstep(0.50 + 0.14 * layer, 0.72 + 0.16 * layer, curl);
	ALPHA = stands * (0.28 + 0.62 * edge) + 0.16 * edge * edge * (1.0 - layer);
	ALBEDO = dye * (1.1 + 0.35 * layer) + vec3(0.085, 0.07, 0.045);
	ROUGHNESS = 1.0;
}
