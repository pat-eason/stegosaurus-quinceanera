// What cloth does under a hand. One dent follows the cursor, four more are
// where it just was, still settling, and loose things bend away as it passes.
// See scripts/ui/feel.gd. Call touched() in vertex() and dented() in fragment().

global uniform vec4 touch_0; // Where in the world, and how deep.
global uniform vec4 touch_1;
global uniform vec4 touch_2;
global uniform vec4 touch_3;
global uniform vec4 touch_4;
global uniform vec3 touch_way; // Which way the hand pushes.
// Which way this thing leans, and the height it's rooted at.
instance uniform vec4 sway = vec4(0.0);
// How much of a dent its points really take. None for flat things in layers,
// which would sink into each other. Below zero it is hard and keeps its light too.
instance uniform float give = 0.0;

const float DENT = 30.0; // One over the radius squared.

float dent_at(vec3 p, vec4 t) {
	vec3 d = p - t.xyz;
	return t.w * exp(-dot(d, d) * DENT);
}

bool being_touched() {
	return abs(touch_0.w) + abs(touch_1.w) + abs(touch_2.w) + abs(touch_3.w) + abs(touch_4.w) > 0.0005;
}

vec3 touched(vec3 v, vec3 n, mat4 model) {
	if (dot(sway.xyz, sway.xyz) < 1e-7 && (give <= 0.0 || !being_touched())) return v;
	mat3 turn = mat3(model);
	vec3 p = (model * vec4(v, 1.0)).xyz;
	float up = min(abs(p.y - sway.w), 1.3);
	vec3 moved = sway.xyz * up * up;
	float deep = dent_at(p, touch_0) + dent_at(p, touch_1) + dent_at(p, touch_2) + dent_at(p, touch_3) + dent_at(p, touch_4);
	moved += touch_way * deep * give; // All one way, or thin things would swell.
	return v + inverse(turn) * moved;
}

// How one dent tips the cloth: into the hollow, with a wrinkle or two around it.
vec3 slope_at(vec3 p, vec4 t) {
	vec3 d = p - t.xyz;
	float r2 = dot(d, d);
	float r = sqrt(r2) + 0.0001;
	return d * t.w * (DENT * 3.4 * exp(-r2 * DENT) - 5.0 / r * sin(r * 42.0) * exp(-r2 * 11.0) * smoothstep(0.08, 0.2, r));
}

// The same dents again in the light, for cloth too flat to have any points to move.
vec3 dented(vec3 normal, vec3 vertex, mat4 view, mat4 inv_view) {
	if (give < 0.0 || !being_touched()) return normal;
	vec3 p = (inv_view * vec4(vertex, 1.0)).xyz;
	vec3 slope = slope_at(p, touch_0) + slope_at(p, touch_1) + slope_at(p, touch_2) + slope_at(p, touch_3) + slope_at(p, touch_4);
	slope /= 1.0 + 0.9 * length(slope); // Never so steep that it turns black.
	return normalize(normal - mat3(view) * slope);
}
