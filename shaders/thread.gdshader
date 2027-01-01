shader_type spatial;
// The thread has no UVs. Its baked color darkens where a stitch dives in.
render_mode diffuse_burley, specular_disabled;
#include "res://shaders/touch.gdshaderinc"

varying float twist;

void vertex() {
	twist = COLOR.r * 7.0 + dot(NORMAL, vec3(0.45, 0.35, -0.55));
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	float fade = 1.0 - smoothstep(0.22, 0.58, fwidth(twist));
	float groove = 0.5 + 0.5 * cos(TAU * twist);
	ALBEDO = COLOR.rgb * (1.04 + fade * (0.2 - 0.63 * groove * groove));
	ROUGHNESS = 0.96;
	AO_LIGHT_AFFECT = 0.4;
}
