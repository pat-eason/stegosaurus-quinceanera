shader_type spatial;
// Stiff net under the ruffles.
render_mode cull_disabled, specular_disabled, depth_draw_never;
#include "res://shaders/touch.gdshaderinc"

uniform bool dyed = false;
uniform vec3 trim_dye : source_color;

// UV2.x runs from 0 at the seam to 1 at the hem.
void vertex() {
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	vec2 mesh = UV.x * 141.0 + vec2(1.0, -1.0) * UV2.x * 27.0;
	vec2 width = max(fwidth(mesh), vec2(0.001));
	vec2 dist = abs(fract(mesh + 0.5) - 0.5);
	// Average each diagonal separately as the net turns away.
	vec2 strand = 1.0 - smoothstep(0.115 - 0.6 * width, 0.115 + 0.6 * width, dist);
	vec2 lace = mix(strand, vec2(0.23), smoothstep(vec2(0.20), vec2(0.50), width));
	float thread = lace.x + lace.y - lace.x * lace.y;
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	float edge = 1.0 - smoothstep(0.975, 1.0, UV2.x);
	float facing = smoothstep(0.0, 0.48, abs(dot(NORMAL, VIEW)));
	vec3 dye = COLOR.rgb;
	dye = dyed ? trim_dye * clamp(dye.r / 0.8, 0.0, 1.1) : dye;
	float pink = smoothstep(0.0, 0.25, dye.r - dye.b) * smoothstep(0.0, 0.10, dye.b - dye.g);
	ALBEDO = mix(dye * 1.22, vec3(1.0, 0.32, 0.46), pink * 0.72);
	ALBEDO *= mix(0.68, 1.0, open);
	ALPHA = 0.93 * thread * mix(0.56, 1.0, facing) * edge;
	ALPHA *= mix(0.44, 1.0, open) * mix(0.14, 1.0, smoothstep(0.42, 0.62, UV2.x));
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.35;
}
