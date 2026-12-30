shader_type spatial;
// Wool felt: a flat color broken up by fibers, with a soft light rim.
// The same file draws the base and, when layer > 0, the fuzz shells around it.
render_mode diffuse_burley, specular_disabled;

uniform vec3 color : source_color = vec3(0.5, 0.6, 0.4);
uniform vec3 belly_color : source_color = vec3(0.85, 0.8, 0.62);
uniform vec3 spot_color : source_color = vec3(0.2, 0.32, 0.22);
uniform vec3 thread_color : source_color = vec3(0.95, 0.9, 0.75);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float fiber_scale = 2.6;
uniform float layer : hint_range(0.0, 1.0) = 0.0;
uniform float fuzz_length = 0.03;
// Body pattern: UV.x runs around the body (0.5 is the belly), UV.y along it.
uniform bool body_pattern = false;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	VERTEX += NORMAL * layer * fuzz_length;
}

vec4 sample_fibers(vec2 uv, float scale) {
	if (body_pattern) {
		return texture(fibers, uv * vec2(2.2, 1.6) * scale);
	}
	vec3 w = pow(abs(local_normal), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(fibers, local_pos.zy * scale) * w.x
		+ texture(fibers, local_pos.xz * scale) * w.y
		+ texture(fibers, local_pos.xy * scale) * w.z;
}

void fragment() {
	vec4 coarse = sample_fibers(UV, fiber_scale);
	vec3 base = color;
	if (body_pattern) {
		float around = abs(UV.x - 0.5);
		float wobble = (coarse.r - 0.5) * 0.02;
		base = mix(belly_color, base, smoothstep(0.17, 0.18, around + wobble));
		float spots = texture(fibers, UV * vec2(0.55, 0.33) + 0.37).b;
		base = mix(base, spot_color, smoothstep(0.60, 0.62, spots) * step(0.24, around));
		float seam = smoothstep(0.022, 0.014, abs(around - 0.185));
		float stitch = step(0.5, fract(UV.y * 11.0));
		base = mix(base, thread_color, seam * stitch);
	}
	if (layer > 0.0) {
		// Each shell keeps only the longer hairs, so the outline looks fuzzy.
		float hair = sample_fibers(UV, fiber_scale * 3.0).g;
		if (hair < 0.44 + layer * 0.28) {
			discard;
		}
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = base * (0.5 + 0.95 * coarse.r) * (1.0 + 0.25 * layer) + base * rim * 0.35;
	ROUGHNESS = 1.0;
}
