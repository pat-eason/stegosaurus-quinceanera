shader_type canvas_item;
// Tilt-shift: one sharp band across the screen, melting into blur above and
// below, plus slightly richer color. This is what makes the room read as a toy.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float focus = 0.5;
uniform float sharp_half_height = 0.21;
uniform float falloff = 0.24;
uniform float max_blur = 0.018; // As a fraction of screen height.
uniform float saturation = 1.1;

void fragment() {
	float away = max(abs(SCREEN_UV.y - focus) - sharp_half_height, 0.0) / falloff;
	float radius = smoothstep(0.0, 1.0, away) * max_blur / SCREEN_PIXEL_SIZE.y;
	vec3 color = texture(screen, SCREEN_UV).rgb;
	if (radius > 0.4) {
		// Nine reads of a shrunken copy of the screen, cheap enough for a phone.
		float lod = log2(1.0 + radius * 0.42);
		vec2 far = SCREEN_PIXEL_SIZE * radius * 0.78;
		vec2 near = far * 0.42;
		vec3 sum = textureLod(screen, SCREEN_UV, lod).rgb * 1.4;
		sum += textureLod(screen, SCREEN_UV + vec2(far.x, 0.0), lod).rgb;
		sum += textureLod(screen, SCREEN_UV - vec2(far.x, 0.0), lod).rgb;
		sum += textureLod(screen, SCREEN_UV + vec2(0.0, far.y), lod).rgb;
		sum += textureLod(screen, SCREEN_UV - vec2(0.0, far.y), lod).rgb;
		sum += textureLod(screen, SCREEN_UV + vec2(near.x, near.y) * 1.6, lod).rgb;
		sum += textureLod(screen, SCREEN_UV + vec2(-near.x, near.y) * 1.6, lod).rgb;
		sum += textureLod(screen, SCREEN_UV + vec2(near.x, -near.y) * 1.6, lod).rgb;
		sum += textureLod(screen, SCREEN_UV - vec2(near.x, near.y) * 1.6, lod).rgb;
		color = sum / 9.4;
	}
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(grey), color, saturation);
	vec2 edge = SCREEN_UV - 0.5;
	COLOR = vec4(color * (1.0 - dot(edge, edge) * 0.25), 1.0);
}
