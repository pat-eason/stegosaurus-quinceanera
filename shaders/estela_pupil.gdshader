shader_type spatial;
// A diffuse reflection from below the lens, leaving the upper glint clear.
varying vec2 lens;

void vertex() {
	lens = NORMAL.xy;
}

void fragment() {
	float band = smoothstep(-0.02, 0.43, -lens.y + 0.13 * lens.x);
	float fade = 1.0 - smoothstep(0.60, 1.0, length(lens));
	ALBEDO = vec3(0.003, 0.002, 0.004);
	EMISSION = vec3(0.026, 0.024, 0.029) * band * fade;
	ROUGHNESS = 0.32;
	SPECULAR = 0.32;
}
