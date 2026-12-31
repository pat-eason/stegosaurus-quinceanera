shader_type spatial;
// Real stitches, twisted from two strands.
render_mode diffuse_burley, specular_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	AO_LIGHT_AFFECT = 0.4;
}
