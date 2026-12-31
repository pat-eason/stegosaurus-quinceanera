shader_type spatial;
// The sewing room beyond the table at night, as a lens sees it: a window, a
// lamp, shelves of folded felt and strings of lights, all far out of focus.
// Only films look low enough to need it.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

varying vec3 way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// A soft rounded box: 1 inside, 0 outside, blurred over `soft`.
float block(vec2 p, vec2 half_size, float soft) {
	vec2 d = abs(p) - half_size + soft;
	return 1.0 - smoothstep(0.0, soft * 2.0, length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) + soft * 0.5);
}

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(way);
	float tall = asin(clamp(d.y, -1.0, 1.0));
	// The same corner of the room three times round, so no direction is empty.
	const float WALL = 2.0943951;
	float around = atan(d.x, -d.z) + 0.30;
	float side = floor(around / WALL + 0.5);
	vec2 at = vec2(around - side * WALL, tall);

	vec3 color = mix(vec3(0.30, 0.13, 0.10), vec3(0.11, 0.045, 0.10), smoothstep(0.0, 0.75, tall));

	// Shelves of folded felt.
	for (int row = 0; row < 2; row++) {
		vec2 p = at - vec2(0.02, 0.10 + float(row) * 0.17);
		float cell = floor(p.x / 0.095);
		float inside = fract(p.x / 0.095) - 0.5;
		float pick = hash(vec2(cell, float(row) + side * 7.0));
		vec3 cloth = pick > 0.75 ? vec3(0.62, 0.20, 0.30) : pick > 0.5 ? vec3(0.16, 0.42, 0.42) : pick > 0.25 ? vec3(0.66, 0.42, 0.14) : vec3(0.38, 0.24, 0.46);
		float high = 0.035 + 0.025 * hash(vec2(cell, 9.0));
		float pile = block(vec2(inside * 0.095, p.y - high + 0.05), vec2(0.040, high), 0.016) * step(abs(p.x), 0.38);
		color = mix(color, cloth * 0.62, pile * 0.85);
		color = mix(color, vec3(0.20, 0.09, 0.06), block(p + vec2(0.0, 0.062), vec2(0.40, 0.014), 0.010));
	}

	// A window with the evening outside it.
	vec2 w = at - vec2(-0.66, 0.27);
	float glass = block(w, vec2(0.17, 0.20), 0.022);
	vec3 evening = mix(vec3(0.62, 0.42, 0.58), vec3(0.15, 0.20, 0.44), smoothstep(-0.16, 0.16, w.y));
	evening += vec3(0.75, 0.72, 0.62) * smoothstep(0.050, 0.034, length(w - vec2(0.06, 0.08))); // The moon.
	color = mix(color, vec3(0.42, 0.22, 0.13), block(w, vec2(0.20, 0.23), 0.022));
	color = mix(color, evening, glass);
	color = mix(color, vec3(0.42, 0.22, 0.13), glass * max(smoothstep(0.020, 0.004, abs(w.x)), smoothstep(0.020, 0.004, abs(w.y))));

	// A lamp, and the light it throws up the wall.
	vec2 l = at - vec2(0.66, 0.25);
	color += vec3(0.95, 0.50, 0.17) * 0.75 * exp(-dot(l, l) * 11.0);
	float slope = 0.105 - l.y * 0.42;
	float shade = smoothstep(slope + 0.012, slope - 0.012, abs(l.x)) * smoothstep(0.085, 0.062, abs(l.y));
	color = mix(color, vec3(1.0, 0.76, 0.42), shade);
	color = mix(color, vec3(0.26, 0.11, 0.08), smoothstep(0.016, 0.004, abs(l.x)) * smoothstep(-0.07, -0.09, l.y));

	// Fairy lights, sagging between nails.
	for (int line = 0; line < 2; line++) {
		float wide = 0.80 + 0.27 * float(line);
		float t = around / wide + float(line) * 0.37;
		float sag = fract(t) - 0.5;
		float number = floor(t * 11.0);
		float spot = (number + 0.5) / 11.0;
		float dip = fract(spot) - 0.5;
		vec2 bulb = vec2((t - spot) * wide * cos(tall), tall - (0.50 + 0.13 * float(line)) - (dip * dip - 0.25) * 0.42);
		float pick = hash(vec2(number, float(line)));
		vec3 tint = pick > 0.8 ? vec3(1.0, 0.45, 0.50) : pick > 0.62 ? vec3(0.45, 0.85, 0.78) : vec3(1.0, 0.76, 0.38);
		float disk = length(bulb);
		color += tint * (smoothstep(0.030, 0.024, disk) * 0.62 + 0.22 * exp(-disk * 26.0));
		color -= 0.03 * smoothstep(0.006, 0.0, abs(tall - (0.50 + 0.13 * float(line)) - (sag * sag - 0.25) * 0.42));
	}
	ALBEDO = max(color, vec3(0.0)) * 0.5; // Dimmer than the table, so the eye stays on the party.
}
