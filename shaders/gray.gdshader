shader_type canvas_item;
// An icon put aside: no color, a little paler.

void fragment() {
	float gray = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = vec3(clamp(((gray - 0.5) * 0.6 + 0.5) * 1.25, 0.0, 1.0));
	COLOR.a *= 0.62;
}
