shader_type spatial;
// Cloth tape. UV.x measures distance along the curve.
render_mode specular_disabled, cull_disabled;

void fragment() {
	float tick = UV.x * 10.0;
	float blur = max(fwidth(tick) * 0.5, 0.001);
	float number = mod(floor(tick + 0.5), 10.0);
	float major = step(number, 0.5);
	float half_unit = step(abs(number - 5.0), 0.5);
	float reach = 0.24 + 0.12 * mod(number + 1.0, 2.0) + 0.44 * major + 0.28 * half_unit;
	float width = 0.09 + 0.08 * major + 0.04 * half_unit;
	float distance_to_tick = abs(fract(tick + 0.5) - 0.5);
	float ink = 1.0 - smoothstep(width - blur, width + blur, distance_to_tick);
	ink *= step(UV.y, reach) * (1.0 - smoothstep(0.18, 0.5, blur));
	float edge = min(UV.y, 1.0 - UV.y);
	vec3 cotton = mix(vec3(0.24, 0.09, 0.025), vec3(0.83, 0.50, 0.155), smoothstep(0.0, 0.08, edge));
	cotton *= 1.0 - 0.4 * (1.0 - smoothstep(0.01, 0.035, abs(UV.y - 0.865)));
	ALBEDO = mix(cotton, vec3(0.105, 0.045, 0.026), ink * step(0.065, UV.y));
	ROUGHNESS = 1.0;
}
