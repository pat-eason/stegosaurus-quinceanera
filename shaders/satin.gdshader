shader_type spatial;
// Satin and ribbon. COLOR is the dye, COLOR.a how open the back is.
// UV runs along and down the cloth in meters. UV2.x is 1 for matte ribbon,
// UV2.y how open the front is.
render_mode diffuse_burley, cull_disabled, specular_schlick_ggx;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;

void fragment() {
	float ribbon = UV2.x;
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	vec3 crush = texture(fibers, UV * vec2(3.1, 2.3)).rgb;
	vec3 wool = texture(fibers, UV * 9.0).rgb;
	vec3 flat_normal = NORMAL;
	NORMAL = normalize(NORMAL + (crush - 0.5) * 0.42 * (1.0 - ribbon));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Satin gleams where it turns, and goes deep in the folds.
	float gleam = smoothstep(0.55, 0.98, dot(NORMAL, normalize(VIEW + vec3(0.25, 0.75, 0.15)))) * (1.0 - ribbon);
	vec3 dye = COLOR.rgb * mix(0.42, 1.0, open);
	vec3 cloth = dye * (0.86 + 0.18 * facing) + (dye * 0.65 + 0.03) * gleam * open * 0.6;
	ALBEDO = mix(cloth, dye * (0.80 + 0.5 * wool.r), ribbon);
	ROUGHNESS = mix(0.50, 0.9, ribbon);
	SPECULAR = mix(0.35, 0.1, ribbon);
	AO = open;
	AO_LIGHT_AFFECT = 0.4;
	BACKLIGHT = COLOR.rgb * 0.10;
}
