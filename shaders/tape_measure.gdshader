shader_type spatial;
// Yellow cloth tape with printed ticks. UV.x is distance along it.
render_mode specular_disabled, cull_disabled;
void fragment() {
	float unit = fract(UV.x * 5.0);
	float step_number = mod(floor(UV.x * 5.0), 5.0);
	float reach = step_number < 0.5 ? 0.55 : 0.28;
	float ink = step(unit, 0.13) * step(UV.y, reach);
	float hem = step(abs(UV.y - 0.5), 0.44);
	vec3 c = mix(vec3(0.72, 0.42, 0.06), vec3(0.93, 0.68, 0.18), hem);
	ALBEDO = mix(c, vec3(0.16, 0.08, 0.06), ink * hem);
	ROUGHNESS = 1.0;
}
