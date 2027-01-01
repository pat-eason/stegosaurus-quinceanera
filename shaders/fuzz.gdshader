shader_type spatial;
// Thin shells of loose wool. Each tip bends further from its root.
render_mode blend_mix, depth_draw_never, specular_disabled;
#include "res://shaders/touch.gdshaderinc"

uniform sampler2D color_map : source_color, filter_linear_mipmap;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap;
uniform float layer = 0.5;
uniform float long = 0.0055;
uniform float density = 450.0;
// 1 where the painted loops stand up instead of short straight hairs.
uniform float loops = 0.0;
uniform float purse = 0.0;

void vertex() {
	VERTEX += NORMAL * layer * long;
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

void fragment() {
	vec2 p = UV * density;
	vec2 span = fwidth(p);
	float pixel = max(span.x, span.y);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 orm = texture(orm_map, UV).rgb;
	vec3 dye = texture(color_map, UV, 0.75).rgb;
	if (purse > 0.0) {
		float gather = purse * COLOR.b;
		orm = mix(orm, texture(orm_map, UV2).rgb, gather);
		dye = mix(dye, texture(color_map, UV2, 0.75).rgb, gather);
	}
	// Keep the outline soft when several strands share one pixel.
	float fade = 1.0 - smoothstep(0.32, 0.9, pixel);
	float reach = fract(52.982 * fract(dot(floor(p), vec2(0.06711, 0.00584))));
	vec2 q = fract(p) - 0.5;
	q.x += (reach - 0.5) * (q.y + layer * layer * 0.5);
	float strand = 1.0 - smoothstep(0.08, 0.28 + pixel * 0.3, length(q * vec2(1.6, 0.8)));
	strand *= smoothstep(layer * 0.65, layer * 0.85 + 0.15, reach);
	float veil = 0.31 * edge * edge * (1.0 - layer * 0.85);
	float short_hair = smoothstep(0.55, 0.95, orm.b) * (veil + fade * strand * (0.18 + 0.53 * edge));
	// A loop is widest at its root, so higher shells keep only its middle.
	float curl = smoothstep(0.76 + 0.08 * layer, 0.88 + 0.07 * layer, orm.b) * (0.55 + 0.45 * edge) + step(0.5, orm.b) * veil * 0.6;
	ALPHA = mix(short_hair, curl, loops);
	ALBEDO = dye * (1.12 + 0.3 * layer) + 0.035;
	ROUGHNESS = 1.0;
	AO = mix(orm.r, 1.0, layer * 0.5);
	AO_LIGHT_AFFECT = 0.4;
}
