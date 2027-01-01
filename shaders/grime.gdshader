shader_type spatial;
render_mode cull_back;
// A floor nobody has mopped: a dull film with rings where cups stood. Where the
// mop has been it is wet and catches the light, and then it dries to a gleam.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform mat4 view; // From the room to the camera the mask was made for.
uniform float scale = 10.0;
uniform vec2 corner;
uniform vec2 span = vec2(1.0);
uniform float wiped = 0.0;
uniform float flash = 0.0;
uniform float glow = 0.0;
uniform float wet = 1.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.008;
}

void fragment() {
	vec3 seen = (view * vec4(at, 1.0)).xyz;
	vec2 flat_at = seen.xy / -seen.z * scale;
	vec2 uv = (flat_at - corner) / span;
	vec4 wool = texture(fibers, at.xz * 0.6);
	vec4 cloud = texture(fibers, at.xz * 0.11 + 0.2);
	float dirt = texture(mask, uv).r * smoothstep(-0.06, 0.0, uv.x * 1.06 - wiped * 1.13);
	float film = smoothstep(0.34, 0.6, dirt + (wool.r - 0.5) * 0.25);
	vec3 murk = mix(vec3(0.30, 0.23, 0.17), vec3(0.50, 0.41, 0.31), smoothstep(0.25, 0.75, cloud.b * 0.7 + wool.r * 0.4));
	// Rings from cups, one here and there.
	vec2 cell = floor(at.xz * 1.25);
	float chance = fract(sin(dot(cell, vec2(12.9, 78.2))) * 437.5);
	vec2 off = fract(at.xz * 1.25) - vec2(0.35 + 0.3 * chance, 0.4 + 0.25 * fract(chance * 7.0));
	float ring = smoothstep(0.022, 0.0, abs(length(off) - 0.13)) * step(0.55, chance);
	murk = mix(murk, vec3(0.42, 0.10, 0.16), ring * 0.7);
	murk = mix(murk, vec3(0.95, 0.55, 0.08), glow * 0.4);
	float shine = (1.0 - film) * wet;
	// Long soft streaks of window light lying on the water.
	float streak = smoothstep(0.55, 1.0, sin(at.x * 2.1 + at.z * 0.6 + cloud.g * 2.0)) * 0.5;
	float run = exp(-pow((uv.x - flash * 1.6 + 0.3) * 8.0, 2.0)) * step(0.001, flash) * step(flash, 0.999);
	ALBEDO = mix(vec3(0.93, 0.98, 1.0), murk, film);
	EMISSION = vec3(1.0, 0.95, 0.82) * run * 0.6 * (1.0 - film);
	ROUGHNESS = mix(0.12, 1.0, film);
	SPECULAR = mix(0.7, 0.0, film);
	ALPHA = max(film * 0.66, max(shine * (0.10 + 0.24 * streak), run * 0.6));
}
