shader_type spatial;
// Wool felt: a flat color broken up by fibers, with a soft light rim.
// The same file draws the base and, when layer > 0, the fuzz shells around it.
render_mode diffuse_burley, specular_disabled;
#include "res://shaders/touch.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5, 0.6, 0.4);
uniform vec3 belly_color : source_color = vec3(0.85, 0.8, 0.62);
uniform vec3 spot_color : source_color = vec3(0.2, 0.32, 0.22);
uniform vec3 thread_color : source_color = vec3(0.95, 0.9, 0.75);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform float fiber_scale = 1.7;
uniform bool soft_wool = false;
uniform float layer : hint_range(0.0, 1.0) = 0.0;
uniform float fuzz_length = 0.03;
// Body pattern: UV.x runs around the body (0.5 is the belly), UV.y along it.
uniform bool body_pattern = false;
uniform bool spots = false;
uniform float stitch_rate = 11.0;
// A band of patterned scrap sewn across the body, as distances along UV.y.
uniform vec2 band = vec2(0.0);
uniform vec3 band_color : source_color = vec3(1.0);
// 1 gingham, 2 dots, 3 floral, 4 quilt, 5 wound thread, 6 yarn, 7 stripes.
uniform int pattern = 0;
uniform vec3 accent : source_color = vec3(1.0);
uniform vec3 accent_2 : source_color = vec3(1.0, 0.7, 0.2);
uniform float pattern_scale = 8.0;
uniform bool pattern_on_uv = false;

// Joined parts carry their own colors, and skinned ones also carry where each
// point sat before the bones moved it, so the felt never slides.
uniform bool painted = false;
uniform bool rest_in_custom = false;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = rest_in_custom ? CUSTOM0.xyz : VERTEX;
	local_normal = rest_in_custom ? CUSTOM1.xyz : NORMAL;
	VERTEX += NORMAL * layer * fuzz_length;
	VERTEX = touched(VERTEX, NORMAL, MODEL_MATRIX);
}

// A soft-edged run of thread. It fades out before it can shimmer in the distance.
vec3 stitched_line(vec3 cloth, float across, float along, float half_width) {
	float soft = max(fwidth(across), 0.0001);
	float blur = max(fwidth(along), 0.001);
	if (soft_wool) {
		// A rounded stitch with a crease pressed into the cloth underneath.
		float tip = max(abs(fract(along) - 0.5) - 0.20, 0.0) * 8.0;
		float d = length(vec2(across / half_width, tip));
		float pixel = max(soft / half_width, 4.0 * blur);
		float aa = clamp(0.6 * pixel, 0.12, 1.0);
		float thread = clamp(0.5 + (1.0 - d) * 0.5 / aa, 0.0, 1.0);
		float crease = clamp(1.8 - d, 0.0, 1.0);
		vec3 sewn = mix(cloth * (1.0 - 0.34 * crease), thread_color * (1.12 - 0.28 * d), thread);
		return mix(sewn, cloth, smoothstep(1.25, 3.0, pixel));
	}
	float line = 1.0 - smoothstep(half_width - soft, half_width + soft, abs(across));
	float dash = 1.0 - smoothstep(0.29 - blur, 0.29 + blur, abs(fract(along) - 0.5));
	return mix(cloth, thread_color, line * mix(dash, 0.55, smoothstep(0.35, 0.85, blur)));
}

float woven_stripe(float u) {
	float blur = max(fwidth(u), 0.001);
	float stripe = 1.0 - smoothstep(0.25 - blur, 0.25 + blur, abs(fract(u) - 0.5));
	return mix(stripe, 0.5, smoothstep(0.25, 0.75, blur));
}

vec3 flowers(vec2 p, vec3 ground) {
	vec2 cell = floor(p);
	vec2 q = fract(p) - 0.5;
	float turn = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	q += (vec2(turn, fract(turn * 7.0)) - 0.5) * 0.25;
	float r = length(q);
	float petals = 0.26 + 0.09 * cos(atan(q.y, q.x) * 5.0 + turn * 6.28);
	vec3 petal = mix(accent, accent_2, step(0.6, turn));
	vec3 c = mix(ground, petal, 1.0 - smoothstep(petals - 0.03, petals + 0.03, r));
	return mix(c, mix(accent_2, vec3(1.0), step(0.6, turn)), 1.0 - smoothstep(0.08, 0.12, r));
}

vec3 gingham(vec2 p, vec3 ground) {
	return mix(mix(ground, accent, woven_stripe(p.x) * 0.5), accent, woven_stripe(p.y) * 0.5);
}

vec3 dots(vec2 p, vec3 ground) {
	p.x += 0.5 * mod(floor(p.y), 2.0);
	float away = length(fract(p) - 0.5);
	float blur = max(fwidth(p.y), 0.02);
	return mix(ground, accent, 1.0 - smoothstep(0.23 - blur, 0.23 + blur, away));
}

vec3 decorate(vec2 p, vec3 ground) {
	if (pattern == 1) return gingham(p, ground);
	if (pattern == 2) return dots(p, ground);
	if (pattern == 3) return flowers(p, ground);
	if (pattern == 4) { // Quilt squares in three fabrics, sewn together.
		vec2 cell = floor(p);
		vec2 q = fract(p);
		float pick = mod(cell.x + cell.y * 2.0, 3.0);
		vec3 c = ground;
		if (pick > 1.5) c = gingham(p * 4.0, mix(ground, vec3(1.0), 0.55));
		else if (pick > 0.5) c = dots(p * 3.0, accent_2);
		vec2 edge = min(q, 1.0 - q);
		return stitched_line(c, min(edge.x, edge.y), (edge.x < edge.y ? p.y : p.x) * 5.0, 0.033);
	}
	if (pattern == 5) { // Thread wound around a spool.
		// One complete turn across the UV wrap, at any thread density.
		float wind = p.y + p.x;
		float strand = 0.62 + 0.5 * sin(fract(wind) * 3.14159);
		return ground * mix(strand, 0.94, smoothstep(0.3, 0.85, fwidth(wind)));
	}
	if (pattern == 6) { // Yarn wound in crossing bundles.
		vec3 d = normalize(local_pos);
		float bundle = floor(fract(sin(floor(d.x * 2.0 + 9.0) * 3.0 + floor(d.y * 2.0 + 9.0) * 7.0) * 9.7) * 3.0);
		float line = bundle < 1.0 ? d.x + d.y * 0.6 : (bundle < 2.0 ? d.z - d.y * 0.7 : d.y + d.x * 0.3 - d.z * 0.4);
		return ground * (0.6 + 0.55 * abs(sin(line * pattern_scale)));
	}
	if (pattern == 7) return mix(ground, accent, step(0.5, fract(p.x)));
	return ground;
}

// A bump that is only there near an edge.
float ridge(float d, float half_width) {
	return exp(-d * d / (half_width * half_width));
}

// Shapes are cut from a second piece of felt and sewn on: which way their
// edges slope (xy), and how dark the crease beside them is (z).
vec3 sewn_on(vec2 p) {
	float fade = 1.0 - smoothstep(0.03, 0.12, max(fwidth(p.x), fwidth(p.y)));
	if (fade <= 0.0) return vec3(0.0);
	if (pattern == 2 || pattern == 3) {
		vec2 cell = floor(p);
		if (pattern == 2) p.x += 0.5 * mod(cell.y, 2.0);
		vec2 q = fract(p) - 0.5;
		float rim = 0.23;
		if (pattern == 3) {
			float turn = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
			q += (vec2(turn, fract(turn * 7.0)) - 0.5) * 0.25;
			rim = 0.26 + 0.09 * cos(atan(q.y, q.x) * 5.0 + turn * 6.28);
		}
		float r = length(q);
		vec2 out_way = q / max(r, 0.001);
		return vec3(-out_way * ridge(r - rim, 0.035), 0.55 * ridge(r - rim - 0.03, 0.03)) * fade;
	}
	if (pattern == 7 || pattern == 1) {
		float f = fract(p.x);
		float up = ridge(f - 0.5, 0.03);
		float down = ridge(min(f, 1.0 - f), 0.03);
		if (pattern == 7) return vec3(up - down, 0.0, 0.5 * (ridge(f - 0.47, 0.025) + ridge(min(f - 0.03 + step(f, 0.5), 1.03 - f), 0.025) * 0.6)) * fade;
	}
	return vec3(0.0);
}

// Triplanar slopes of the wool itself.
vec3 wool_slope(float scale) {
	vec3 w = local_normal * local_normal;
	w *= w;
	w /= max(w.x + w.y + w.z, 0.0001);
	vec2 x = texture(relief, local_pos.zy * scale).rg - 0.502;
	vec2 y = texture(relief, local_pos.xz * scale).rg - 0.502;
	vec2 z = texture(relief, local_pos.xy * scale).rg - 0.502;
	return vec3(0.0, x.y, x.x) * w.x + vec3(y.x, 0.0, y.y) * w.y + vec3(z.xy, 0.0) * w.z;
}

vec4 sample_fibers(vec2 uv, float scale) {
	if (body_pattern) {
		return texture(fibers, uv * vec2(2.2, 1.6) * scale);
	}
	vec3 w = local_normal * local_normal;
	w *= w;
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(fibers, local_pos.zy * scale) * w.x
		+ texture(fibers, local_pos.xz * scale) * w.y
		+ texture(fibers, local_pos.xy * scale) * w.z;
}

// Wool never takes a dye as bright as paper does.
vec3 dyed(vec3 c) {
	float plain = dot(c, vec3(0.30, 0.57, 0.13));
	return mix(vec3(plain), c, 0.86) * vec3(1.0, 0.985, 0.94);
}

void fragment() {
	NORMAL = dented(NORMAL, VERTEX, VIEW_MATRIX, INV_VIEW_MATRIX);
	vec3 slope = vec3(0.0);
	float crease = 0.0;
	vec4 coarse = sample_fibers(UV, fiber_scale);
	vec3 base = painted ? mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)) : color;
	if (body_pattern) {
		float around = abs(UV.x - 0.5);
		float wobble = (coarse.r - 0.5) * 0.02;
		base = mix(belly_color, base, smoothstep(0.17, 0.18, around + wobble));
		float blobs = spots ? texture(fibers, UV * vec2(0.55, 0.33) + 0.37).b * step(UV.y, 1.15) : 0.0; // On a tail, a spot looks like a hole.
		base = mix(base, spot_color, smoothstep(0.60, 0.62, blobs) * step(0.24, around));
		if (band.y > band.x) {
			float inside = min(UV.y - band.x, band.y - UV.y);
			vec2 cloth = vec2(UV.x * floor(pattern_scale), UV.y * pattern_scale);
			base = mix(base, decorate(cloth, band_color), step(0.0, inside));
			base = stitched_line(base, inside, UV.x * 24.0, 0.0045);
		}
		base = stitched_line(base, around - 0.185, UV.y * stitch_rate, soft_wool ? 0.009 : 0.018);
	} else if (pattern > 0) {
		vec3 n = abs(local_normal);
		vec2 flat_pos = n.y > max(n.x, n.z) ? local_pos.xz : (n.x > n.z ? local_pos.zy : local_pos.xy);
		if (pattern_on_uv) flat_pos = UV;
		vec2 cloth = pattern == 5 ? vec2(UV.x, UV.y * pattern_scale) : flat_pos * pattern_scale;
		base = decorate(cloth, base);
		if (!pattern_on_uv) {
			vec3 sewn = sewn_on(cloth);
			crease = sewn.z;
			slope = n.y > max(n.x, n.z) ? vec3(sewn.x, 0.0, sewn.y) : (n.x > n.z ? vec3(0.0, sewn.y, sewn.x) : vec3(sewn.xy, 0.0));
			slope *= 0.75;
		}
	}
	if (layer > 0.0) {
		// Each shell keeps only the longer hairs, so the outline looks fuzzy.
		float hair = sample_fibers(UV, fiber_scale * 3.0).g;
		if (hair < 0.44 + layer * 0.28) {
			discard;
		}
	}
	base = dyed(base);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	if (soft_wool) {
		float wool = 0.98 + (coarse.r - 0.5) * 0.70 + (coarse.g - 0.5) * 0.29;
		ALBEDO = base * wool * (1.0 + rim * 0.20 + 0.2 * layer);
	} else {
		// Curled fibers at two sizes, like the wool on the birthday girls.
		float fine = sample_fibers(UV, fiber_scale * 2.3).r;
		float hair = (coarse.r - 0.5) + (fine - 0.5) * 0.8;
		ALBEDO = base * max(0.98 + 0.85 * hair, 0.0) * (1.0 + 0.2 * layer) * (1.0 - crease) + (base * 0.5 + 0.05) * rim * 0.5;
		if (!rest_in_custom && !body_pattern) {
			slope += wool_slope(fiber_scale) * 1.5;
			NORMAL = normalize(NORMAL - mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * slope));
		}
	}
	ROUGHNESS = 1.0;
}
