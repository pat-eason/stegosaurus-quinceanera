shader_type canvas_item;
// Everything a film adds after the camera: grade, grain, black bars, the smear
// of a fast move, the jolt of a hit, and punch on the lens.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bars = 0.0; // How far the black bars have closed, 0 to 1.
uniform float bar_height = 0.105;
uniform float jolt = 0.0; // Color fringes and a pale flash, 0 to 1.
uniform vec2 smear = vec2(0.0); // Which way the background streaks, in screens.
uniform float wet = 0.0; // Punch on the lens, 1 when it lands.
uniform float slide = 0.0; // How long it has been running down.
uniform float clock = 0.0;
uniform float grain = 0.045;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 shape = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 uv = SCREEN_UV;

	// Drops bend the picture behind them, like real ones on glass.
	float drop = 0.0;
	float shine = 0.0;
	float depth = 0.0;
	if (wet > 0.0) {
		// Two staggered grids. Only evaluate the bead in this cell of each.
		for (int i = 0; i < 2; i++) {
			float pitch = i == 0 ? 0.39 : 0.235;
			vec2 grid = (SCREEN_UV - 0.5) * shape / pitch + vec2(0.23, 0.61) + float(i) * 3.42;
			float lane = hash(vec2(floor(grid.x), 6.7));
			grid.y += lane - slide * slide * (i == 0 ? 0.12 : 0.035) * (0.5 + lane);
			vec2 cell = floor(grid);
			float seed = hash(cell + 9.7);
			vec2 offset = vec2(hash(cell + 2.1), hash(cell + 5.4)) - 0.5;
			float radius = i == 0 ? 0.09 + 0.11 * seed : 0.025 + 0.055 * seed;
			vec2 q = (fract(grid) - 0.5 - offset * vec2(0.53, 0.24)) / radius;
			// The trailing edge clings to the glass while the belly runs.
			float tail = clamp(-q.y, 0.0, 1.0) * min(slide, 1.5);
			q.y /= 1.0 + tail * (i == 0 ? 0.58 : 0.18);
			q.x = q.x * (1.0 + tail * 0.48) + tail * (seed - 0.5) * 0.24;
			float r2 = dot(q, q);
			float mask = step(0.26, seed) * (1.0 - smoothstep(0.84, 1.0, r2)) * wet;
			if (mask > drop) {
				drop = mask;
				depth = sqrt(1.0 - r2);
				uv = SCREEN_UV - q * radius * pitch / shape * (0.48 + r2) * mask;
				vec2 glint = (q + vec2(0.32, 0.52)) * vec2(0.65, 1.4);
				shine = 0.78 * (1.0 - smoothstep(0.005, 0.044, dot(glint, glint)));
				shine += 0.48 * max(q.y, 0.0) * smoothstep(0.45, 0.85, r2);
			}
		}
	}

	vec2 middle = uv - 0.5;
	vec3 color;
	if (dot(smear, smear) > 0.000001) {
		vec3 sum = vec3(0.0);
		// The middle stays sharp, because that is where the camera is looking.
		float spread = smoothstep(0.20, 0.60, length(middle * shape));
		for (int i = -4; i <= 4; i++) {
			sum += texture(screen, uv + smear * spread * float(i) / 4.0).rgb;
		}
		color = sum / 9.0;
	} else {
		color = texture(screen, uv).rgb;
	}
	if (jolt > 0.0) {
		color.r = texture(screen, uv + middle * jolt * 0.045).r;
		color.b = texture(screen, uv - middle * jolt * 0.045).b;
	}
	vec3 juice = color * vec3(1.0, 0.58, 0.67) * (0.58 + 0.42 * depth);
	juice += vec3(0.22, 0.012, 0.045) * depth + vec3(1.0, 0.94, 0.83) * shine;
	color = mix(color, juice, drop);

	// Warm lights, plum shadows, and a little more contrast than the game has.
	float light = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(light), color, 1.16);
	color = mix(color, color * color * (3.0 - 2.0 * color), 0.30);
	color += mix(vec3(0.022, -0.004, 0.030), vec3(0.030, 0.012, -0.030), smoothstep(0.1, 0.8, light));
	vec2 corner = SCREEN_UV - 0.5;
	color *= 1.0 - dot(corner, corner) * 0.75;
	float speck = hash(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 1.5) + floor(clock * 24.0) * 17.0) - 0.5;
	color += speck * grain;
	color = mix(color, vec3(1.0, 0.95, 0.84), jolt * jolt * 0.55);

	float bar = step(SCREEN_UV.y, bars * bar_height) + step(1.0 - bars * bar_height, SCREEN_UV.y);
	COLOR = vec4(mix(color, vec3(0.055, 0.030, 0.060), min(bar, 1.0)), 1.0);
}
