shader_type spatial;
render_mode specular_disabled;

uniform vec3 light_wood : source_color = vec3(0.72, 0.49, 0.31);
uniform vec3 dark_wood : source_color = vec3(0.43, 0.245, 0.16);
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform float plank = 1.6;
varying vec2 table;

void vertex() {
	table = VERTEX.xz;
}

void fragment() {
	float board = table.y / plank;
	float row = floor(board);
	float tint = fract(row * 0.618 + 0.34);
	// Let long pores follow the same bends as the wider growth rings.
	vec2 uv = table * vec2(0.068, 0.23) + vec2(tint, row * 0.37);
	vec2 waves = texture(fibers, uv).gb - 0.5;
	float bend = waves.y + waves.x * 0.055;
	float cross_grain = table.y + bend * 0.42;
	vec3 pores = texture(fibers, vec2(uv.x, cross_grain * 0.56)).rgb;
	float ring = abs(fract(cross_grain * 4.0 + pores.b * 0.46) - 0.5);
	float stain = 0.52 + bend * 0.32 + (pores.g - 0.5) * 0.24 + (pores.r - 0.5) * 0.72;
	stain += 0.135 * smoothstep(0.0, 0.24, ring) + (tint - 0.5) * 0.20;
	vec3 oak = mix(dark_wood, light_wood, stain);

	// Rounded lips catch a little light on one side of the joint.
	float joint = (fract(board + 0.5) - 0.5) * plank;
	float pixel = fwidth(table.y);
	float groove = 1.0 - smoothstep(0.0, 0.033 + pixel, abs(joint));
	float lip = 1.0 - smoothstep(0.0, 0.025 + pixel, abs(joint - 0.036));
	oak *= 1.0 + (0.17 * lip - 0.47 * groove) / (1.0 + pixel * 18.0);

	// The lamp is over the play set, so the far table falls into shade.
	oak *= mix(1.0, 0.42, smoothstep(4.0, 13.0, length(table)));
	ALBEDO = oak;
	ROUGHNESS = 0.8;
}
