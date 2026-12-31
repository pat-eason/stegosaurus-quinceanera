shader_type canvas_item;
// Tilt-shift: one sharp band across the screen, melting into blur above and
// below, plus slightly richer color. This is what makes the room read as a toy.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float focus = 0.5;
uniform float sharp_half_height = 0.21;
uniform float falloff = 0.32;
uniform float max_blur = 0.020; // As a fraction of screen height.
uniform float saturation = 1.18;
uniform int taps = 20;

void fragment() {
	float away = max(abs(SCREEN_UV.y - focus) - sharp_half_height, 0.0) / falloff;
	float amount = smoothstep(0.0, 1.0, away);
	float radius = amount * max_blur;
	vec3 sum = texture(screen, SCREEN_UV).rgb;
	if (radius > SCREEN_PIXEL_SIZE.y * 0.5) {
		float aspect = SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
		// Spacing between taps, in pixels, picks a mip so few taps look smooth.
		float gap = radius / SCREEN_PIXEL_SIZE.y / sqrt(float(taps));
		float lod = max(log2(gap), 0.0);
		sum = textureLod(screen, SCREEN_UV, lod).rgb;
		float weight = 1.0;
		for (int i = 1; i < taps; i++) {
			float r = sqrt(float(i) / float(taps)) * radius;
			float a = float(i) * 2.399963;
			vec3 tap = textureLod(screen, SCREEN_UV + vec2(cos(a) * aspect, sin(a)) * r, lod).rgb;
			// Bright spots spread a little more, like a real lens.
			float w = 1.0 + dot(tap, vec3(0.5));
			sum += tap * w;
			weight += w;
		}
		sum /= weight;
	}
	float grey = dot(sum, vec3(0.299, 0.587, 0.114));
	vec3 rich = mix(vec3(grey), sum, saturation);
	vec2 edge = SCREEN_UV - 0.5;
	COLOR = vec4(rich * (1.0 - dot(edge, edge) * 0.28), 1.0);
}
