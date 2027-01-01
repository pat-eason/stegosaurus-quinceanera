shader_type spatial;
// The props made in art/props. Each place names one of the prop's dyes in UV2.x,
// so one mesh and one picture of its folds can come in any color.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/touch.gdshaderinc"
#include "res://shaders/plush.gdshaderinc"

uniform sampler2D folds : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D blobs : repeat_enable, filter_linear_mipmap;

varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = VERTEX;
	out_way = NORMAL;
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

float stripe(float u) {
	float blur = max(fwidth(u), 0.001);
	float s = 1.0 - smoothstep(0.25 - blur, 0.25 + blur, abs(fract(u) - 0.5));
	return mix(s, 0.5, smoothstep(0.25, 0.75, blur));
}

void fragment() {
	int which = int(UV2.x + 0.5);
	vec3 dye = dyes[which].rgb;
	int kind = int(dyes[which].a + 0.5);
	vec3 base = dye;
	vec3 slope = vec3(0.0);
	float open = COLOR.r;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
	if (kind == THREAD) {
		// Two plies twisted together, with a few loose hairs.
		float ply = UV.x * 2.0 + UV.y * 46.0;
		float far = smoothstep(0.25, 0.7, fwidth(ply));
		float round_ = mix(abs(sin(ply * PI)), 0.64, far);
		float hair = mix(texture(wool, vec2(UV.x * 0.12 + UV.y * 1.5, UV.y * 2.5)).r, 0.5, far * 0.6) - 0.5;
		base *= (0.62 + 0.46 * round_) * (1.0 + 0.55 * hair);
		base *= mix(vec3(0.50, 0.36, 0.34), vec3(1.0), open);
		base += (dye * 0.5 + 0.05) * rim * rim * 0.35;
	} else {
		vec3 fold = texture(folds, UV).rgb;
		NORMAL_MAP = vec3(fold.rg, 1.0);
		open = fold.b;
		vec3 bend = vec3(fold.rg * 2.0 - 1.0, 0.0);
		bend.z = sqrt(max(1.0 - dot(bend.xy, bend.xy), 0.0));
		vec3 n = normalize(TANGENT * bend.x + BINORMAL * bend.y + NORMAL * bend.z);
		vec3 w = sides(out_way);
		vec3 big = curls(at, w, 1.55);
		vec3 small = curls(at + 0.17, w, 3.4);
		if (kind == CURLY || kind == SHORT || kind == CHECKED) {
			float much = kind == CURLY ? 1.0 : (kind == SHORT ? 0.55 : 0.30);
			// Wool is never one color: it drifts warm and cool, and pale hairs lie on top.
			float drift = texture(blobs, at.xy * 0.9 + at.z * 0.7).b * 0.5 + texture(blobs, at.zy * 2.1 + at.x).b * 0.5;
			if (kind == CHECKED) {
				vec2 p = (w.y > max(w.x, w.z) ? at.xz : (w.x > w.z ? at.zy : at.xy)) * 24.0;
				base = mix(vec3(0.90, 0.84, 0.68), dye, (stripe(p.x) + stripe(p.y)) * 0.5);
			}
			base *= mix(vec3(0.84, 0.90, 1.0), vec3(1.16, 1.06, 0.88), smoothstep(0.25, 0.75, drift));
			float hair = (big.r - 0.50) * 1.5 + (small.r - 0.50) * 0.55;
			base *= max(1.14 + hair * 0.95 * much, 0.2);
			vec3 strand = mix(dye, vec3(dot(dye, vec3(0.33))), 0.15) * 1.35 + vec3(0.24, 0.20, 0.12);
			base = mix(base, strand, smoothstep(0.58, 0.90, big.r) * 0.75 * much);
			slope = spread(big, out_way, at, w, 1.55) * 0.55 * much + spread(small, out_way, at, w, 3.4) * 0.35 * much;
			base += (dye * 0.65 + 0.06) * rim * rim * rim * 0.55;
		} else if (kind == WOOD) {
			float ring = texture(blobs, vec2(at.y * 0.35, (at.x + at.z) * 2.4)).b * 7.0 + (at.x - at.z) * 30.0;
			float grain = mix(0.5 + 0.5 * sin(ring * 3.0), 0.5, smoothstep(0.3, 1.5, fwidth(ring * 3.0)));
			base *= 0.78 + 0.32 * grain + (texture(blobs, vec2(at.y * 1.2, (at.x + at.z) * 17.0)).r - 0.5) * 0.5;
			ROUGHNESS = 0.55;
			SPECULAR = 0.4;
		} else if (kind == SATIN) {
			ROUGHNESS = 0.42;
			SPECULAR = 0.5;
		} else if (kind == POLISHED) {
			ROUGHNESS = 0.22;
			SPECULAR = 0.55;
			base += base * rim * rim * 0.25;
		} else if (kind == GLOW) {
			EMISSION = dye * 1.5;
		}
		// Folds glow with their own color, as thick wool does, instead of going brown.
		vec3 deep = mix(vec3(0.62, 0.48, 0.46), 0.50 + 0.38 * dye, 0.6);
		base *= mix(kind == SHORT ? mix(deep, vec3(1.0), 0.45) : deep, vec3(1.0), smoothstep(0.0, 0.75, open));
		// Folds first, then the hairs on them.
		NORMAL = normalize(n - mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * slope));
	}
	NORMAL = dented(NORMAL, VERTEX, VIEW_MATRIX, INV_VIEW_MATRIX);
	ALBEDO = base;
	AO = mix(0.7, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
}
