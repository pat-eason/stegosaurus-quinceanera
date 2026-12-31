shader_type spatial;
// The sewing room beyond the table, as a lens sees it: warm, dim, and all out
// of focus. Only films look low enough to need it.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

varying vec3 way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(way);
	float up = d.y;
	vec3 color = mix(vec3(0.27, 0.12, 0.08), vec3(0.13, 0.05, 0.10), smoothstep(-0.05, 0.55, up));
	color += vec3(0.42, 0.22, 0.08) * exp(-abs(up - 0.06) * 7.0);
	float tall = asin(clamp(up, -1.0, 1.0));
	vec2 at = vec2(atan(d.x, d.z) * 9.0, tall * 9.0) / 1.5708;
	at *= 2.4;
	for (int layer = 0; layer < 2; layer++) {
		vec2 p = at * (layer == 0 ? 1.0 : 1.7) + float(layer) * 7.3;
		vec2 cell = floor(p);
		float pick = hash(cell);
		vec2 spot = cell + 0.5 + (vec2(hash(cell + 3.0), hash(cell + 5.0)) - 0.5) * 0.35;
		float size = mix(0.16, 0.31, hash(cell + 9.0));
		float disk = smoothstep(size, size * 0.86, length((p - spot) * vec2(cos(tall), 1.0))) * step(0.62, pick);
		vec3 tint = pick > 0.92 ? vec3(1.0, 0.45, 0.50) : pick > 0.84 ? vec3(0.45, 0.80, 0.75) : vec3(1.0, 0.74, 0.36);
		color += tint * disk * 0.34 * smoothstep(-0.05, 0.1, up) * smoothstep(0.55, 0.25, up);
	}
	ALBEDO = color;
}
