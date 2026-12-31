shader_type spatial;
// Tissue paper with the player's own snips, mirrored across the middle fold.
render_mode cull_disabled, specular_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.4, 0.5);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
// Kind (0 diamond, 1 circle, 2 notch), column from the fold, and row.
uniform vec3 snips[3];
uniform int count = 0;
// Which part shows: 0 the whole sheet, 1 the right half, -1 the left half.
uniform int part = 0;
uniform bool trimmed = false; // A scalloped hem and pinholes, for finished flags.
uniform float flutter = 0.0;
uniform bool folded = false; // Two layers of paper look deeper.

const float WIDE = 1.3; // Width of a sheet whose height is 1.

void vertex() {
	VERTEX.z += sin(TIME * 1.6 + MODEL_MATRIX[3].x * 2.5 + MODEL_MATRIX[3].z * 2.5) * flutter * UV.y;
}

bool cut(vec2 p) {
	for (int i = 0; i < count; i++) {
		vec2 d = p - vec2(snips[i].y * 0.25 * WIDE, 0.2 + snips[i].z * 0.3);
		if (snips[i].x < 0.5) {
			if (abs(d.x) / 0.115 + abs(d.y) / 0.145 < 1.0) return true;
		} else if (snips[i].x < 1.5) {
			if (length(d) < 0.088) return true;
		} else if (d.x < 0.001 && d.x > -0.15 && abs(d.y) < (d.x + 0.15) * 0.75) {
			return true;
		}
	}
	return false;
}

void fragment() {
	float across = part == 0 ? abs(UV.x - 0.5) * WIDE : (part == 1 ? UV.x : 1.0 - UV.x) * 0.5 * WIDE;
	vec2 p = vec2(across, UV.y);
	bool hole = cut(p);
	if (trimmed) {
		hole = hole || length(vec2(fract(across * 8.0) - 0.5, (UV.y - 0.045) * 8.0)) < 0.2;
		hole = hole || UV.y > 0.95 + 0.05 * abs(cos(across * 14.5));
	}
	if (hole) {
		discard;
	}
	float wool = texture(fibers, vec2(across, UV.y) * 1.3).r;
	ALBEDO = color * (0.72 + 0.5 * wool) * (folded ? 0.86 : 1.0);
	// The crease where the sheet was folded.
	ALBEDO *= 1.0 - 0.22 * smoothstep(0.012, 0.0, across);
	BACKLIGHT = color * 0.35;
	ROUGHNESS = 1.0;
}
