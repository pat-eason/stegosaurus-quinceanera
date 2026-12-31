shader_type spatial;
render_mode cull_back, specular_disabled;
// Thick gray lint over whatever it is laid on. The mask is a picture of the
// thing as the player sees it, so everything in view can be swept clean.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform mat4 view; // From the room to the camera the mask was made for.
uniform float scale = 10.0;
uniform vec2 corner;
uniform vec2 span = vec2(1.0);
uniform vec3 lint : source_color = vec3(0.47, 0.43, 0.42);
uniform vec3 lint_light : source_color = vec3(0.70, 0.66, 0.62);
// The last of it is wiped away from left to right when a job is done.
uniform float wiped = 0.0;
uniform float flash = 0.0;
uniform float glow = 0.0;
// What is left after the first pass on things that need polishing.
uniform vec3 film : source_color = vec3(0.62, 0.50, 0.40);
uniform bool polished = false;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.012;
}

void fragment() {
	vec3 seen = (view * vec4(at, 1.0)).xyz;
	vec2 flat_at = seen.xy / -seen.z * scale;
	vec2 uv = (flat_at - corner) / span;
	float dirt = texture(mask, uv).r;
	vec4 wool = texture(fibers, flat_at * 0.55);
	vec4 fluff = texture(fibers, flat_at * 0.17 + 0.3);
	dirt *= smoothstep(-0.06, 0.0, uv.x * 1.06 - wiped * 1.13);
	// Ragged edges, like lint that clings.
	float body = smoothstep(polished ? 0.60 : 0.32, polished ? 0.72 : 0.46, dirt + (wool.r - 0.5) * 0.45);
	vec3 color = mix(lint, lint_light, smoothstep(0.38, 0.78, wool.r * 0.85 + (fluff.b - 0.5) * 0.25 + 0.05));
	color *= 0.94 + 0.12 * fluff.b;
	float edge = body * (1.0 - smoothstep(0.55, 0.95, dirt));
	color = mix(color, lint_light * 1.15, edge * 0.85);
	// Under the lint on furniture and walls is a thin, dull film.
	float dull = polished ? smoothstep(0.20, 0.34, dirt + (wool.r - 0.5) * 0.12) * (1.0 - body) : 0.0;
	color = mix(color, film * (0.85 + 0.3 * fluff.b), step(body, dull));
	float pulse = glow * (0.65 + 0.35 * sin(TIME * 5.0));
	color = mix(color, vec3(0.95, 0.55, 0.08), pulse * 0.6);
	// A run of light over the clean cloth, with its stitches lit.
	float run = exp(-pow((uv.x - flash * 1.6 + 0.3) * 10.0, 2.0)) * step(0.001, flash) * step(flash, 0.999);
	float thread = step(0.4, fract(flat_at.x * 7.0 + floor(flat_at.y * 8.0) * 0.5)) * step(0.80, fract(flat_at.y * 8.0));
	float shine = run * (0.30 + 0.35 * thread) * (1.0 - body);
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.78), shine / max(shine + body + dull * 0.5, 0.001));
	EMISSION = ALBEDO * (pulse * 0.12 * max(body, dull) + shine * 0.7);
	ROUGHNESS = 1.0;
	ALPHA = max(max(body * 0.92, dull * mix(0.52, 0.8, glow)), shine);
}
