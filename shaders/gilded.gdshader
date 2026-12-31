shader_type spatial;
// Gold cord, beads and stones. It paints its own reflections, so it shines in
// every room. UV2.x is 1 for a stone, UV2.y how open the spot is.
render_mode diffuse_burley, specular_schlick_ggx;

void fragment() {
	vec3 around = reflect(-VIEW, NORMAL);
	float sky = smoothstep(-0.25, 0.85, around.y);
	float window = smoothstep(0.80, 0.93, dot(around, normalize(vec3(0.35, 0.75, 0.55))));
	vec3 gold = COLOR.rgb * mix(0.42, 1.12, sky) + vec3(1.0, 0.90, 0.62) * window * 0.55;
	vec3 stone = COLOR.rgb * mix(0.35, 1.25, pow(sky, 2.0)) + vec3(1.0, 0.75, 0.82) * window * 0.8;
	ALBEDO = mix(gold, stone, UV2.x) * mix(0.5, 1.0, UV2.y);
	METALLIC = mix(0.25, 0.0, UV2.x);
	ROUGHNESS = 0.28;
	AO = UV2.y;
}
