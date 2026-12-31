shader_type spatial;
// Cut tissue paper: a flower and a row of holes punched out, and a scalloped hem.
render_mode cull_disabled, specular_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.4, 0.5);
void vertex() {
	VERTEX.z += sin(TIME * 1.6 + MODEL_MATRIX[3].x * 2.5 + MODEL_MATRIX[3].z * 2.5) * 0.02 * UV.y;
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.46)) * vec2(1.2, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	bool hole = r > 0.075 && r < 0.13 + 0.12 * abs(cos(a * 4.0)) && abs(cos(a * 4.0)) > 0.45;
	hole = hole || length(vec2(fract(UV.x * 7.0) - 0.5, (UV.y - 0.12) * 5.0)) < 0.24;
	hole = hole || length(vec2(fract(UV.x * 7.0) - 0.5, (UV.y - 0.80) * 5.0)) < 0.24;
	hole = hole || UV.y > 0.91 + 0.09 * abs(sin(UV.x * 15.708));
	if (hole) {
		discard;
	}
	ALBEDO = color;
	BACKLIGHT = color * 0.35;
	ROUGHNESS = 1.0;
}
