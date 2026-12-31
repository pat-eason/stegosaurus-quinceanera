shader_type spatial;
render_mode specular_disabled;
uniform vec3 light_wood : source_color = vec3(0.71, 0.50, 0.33);
uniform vec3 dark_wood : source_color = vec3(0.50, 0.31, 0.20);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float plank = 1.6;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float row = floor(p.z / plank);
	float grain = texture(fibers, vec2(p.x * 0.035 + row * 0.37, p.z * 0.6 + row * 0.21)).r;
	float gap = smoothstep(0.0, 0.03, abs(fract(p.z / plank) - 0.5) * -1.0 + 0.5);
	ALBEDO = mix(dark_wood, light_wood, grain * 1.1) * mix(0.6, 1.0, gap) * (0.92 + 0.16 * fract(sin(row * 12.9) * 43.7));
	ROUGHNESS = 0.8;
}
