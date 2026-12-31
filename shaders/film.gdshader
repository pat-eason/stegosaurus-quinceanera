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
	vec3 pink = vec3(0.0);
	float drop = 0.0;
	float shine = 0.0;
	if (wet > 0.0) {
		for (int i = 0; i < 13; i++) {
			vec2 seed = vec2(float(i) * 1.7, 3.1);
			float size = mix(0.022, 0.085, pow(hash(seed), 2.0));
			vec2 spot = vec2(hash(seed + 1.0), mix(0.14, 0.80, hash(seed + 2.0)));
			spot.y += slide * slide * size * mix(0.4, 2.2, hash(seed + 3.0));
			vec2 away = (SCREEN_UV - spot) * shape;
			away.y *= away.y < 0.0 ? 1.0 / (1.0 + slide * 1.4) : 1.0; // A tail as it runs.
			away.x *= away.y < 0.0 ? 1.0 - away.y * 4.0 : 1.0;
			float edge = length(away) / size;
			float here = smoothstep(1.0, 0.9, edge) * wet;
			if (here > drop) {
				drop = here;
				uv = SCREEN_UV - away / shape * edge * edge * 1.5;
				shine = smoothstep(0.30, 0.16, length(away / size - vec2(-0.35, -0.4)));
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
	color = mix(color, mix(color, vec3(0.95, 0.12, 0.30), 0.42) + shine * 0.7, drop);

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
