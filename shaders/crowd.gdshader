shader_type spatial;
// Background guests. Every guest of one shape is drawn in a single call. Their
// poses were recorded from real puppets, twelve a second, into a picture that
// this shader reads. It also turns them, and their pupils, toward trouble.
render_mode diffuse_burley, specular_disabled;

const int BODY = 1;
const int SKIN = 2;
const int ACCENT = 3;
const int CLOTH = 4;
const int EYE = 5;
const int PUPIL = 6;
const int POSES = 24; // Per act.
const int GASP = 4; // This act and the next play once, then hold.
const int FAINT = 5;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform highp sampler2D poses : filter_nearest, repeat_disable;
uniform vec3 skins[10] : source_color;
uniform vec3 accents[10] : source_color;
uniform vec3 cloths[10] : source_color;
uniform vec3 cream : source_color = vec3(0.95, 0.89, 0.77);
uniform int first_row = 0;
uniform vec2 band = vec2(0.3, 0.5);

// Poses since the party began. Whole numbers on twos.
uniform float now = 0.0;
// What everyone watches, until something goes wrong somewhere else.
uniform vec3 interest = vec3(0.0);
uniform vec3 cause = vec3(0.0);
uniform float cause_at = -1.0;
uniform float calm_after = 80.0;

varying flat int part;
varying flat int worn;
varying flat vec3 dye;
varying flat vec3 scrap;
varying flat vec3 scrap_2;
varying vec3 rest_pos;
varying vec3 rest_normal;

mat4 bone_at(int bone, int row) {
	return transpose(mat4(
		texelFetch(poses, ivec2(bone * 3, row), 0),
		texelFetch(poses, ivec2(bone * 3 + 1, row), 0),
		texelFetch(poses, ivec2(bone * 3 + 2, row), 0),
		vec4(0.0, 0.0, 0.0, 1.0)));
}

mat4 skin_at(vec4 hold, int row) {
	mat4 a = bone_at(int(hold.x + 0.5), row);
	if (hold.z > 0.99) return a;
	return a * hold.z + bone_at(int(hold.y + 0.5), row) * (1.0 - hold.z);
}

void vertex() {
	part = int(COLOR.a * 10.0 + 0.5);
	int look = int(INSTANCE_CUSTOM.z + 0.5);
	int palette = look % 10;
	int outfit = look / 10;
	worn = outfit;
	rest_pos = VERTEX;
	rest_normal = NORMAL;
	scrap = cloths[palette];
	scrap_2 = accents[palette];
	dye = COLOR.rgb;
	if (part == BODY || part == SKIN) dye = skins[palette];
	else if (part == ACCENT) dye = accents[palette];
	else if (part == CLOTH) dye = cloths[palette];
	else dye = mix(dye / 12.92, pow((dye + 0.055) / 1.055, vec3(2.4)), step(0.04045, dye));

	vec3 home = MODEL_MATRIX[3].xyz;
	float luck = fract(INSTANCE_CUSTOM.x * 0.618);
	float since = floor(now) - cause_at - floor(distance(home.xz, cause.xz) * 1.1) - floor(luck * 3.0);
	bool shocked = cause_at >= 0.0 && since >= 0.0 && since < calm_after + luck * 30.0;

	int act = int((shocked ? INSTANCE_CUSTOM.y : INSTANCE_CUSTOM.w) + 0.5);
	float at = shocked ? since : now + INSTANCE_CUSTOM.x;
	bool once = act == GASP || act == FAINT;
	at = once && at >= 24.0 ? 12.0 + mod(at, 12.0) : mod(at, 24.0);
	int first = first_row + act * POSES;
	mat4 bones = skin_at(CUSTOM1, first + int(at));
	float between = fract(at);
	if (between > 0.001) { // Only when players choose smooth motion.
		int next = int(at) + 1;
		bones = bones * (1.0 - between) + skin_at(CUSTOM1, first + (next < POSES ? next : (once ? 12 : 0))) * between;
	}

	// Where the trouble is, as this guest sees it.
	vec3 toward = transpose(mat3(MODEL_MATRIX)) * ((shocked ? cause : interest) - home - vec3(0.0, 0.7, 0.0));
	float turn = clamp(atan(-toward.x, -toward.z), -2.2, 2.2);
	float share = shocked ? 0.82 * min(1.0, since * 0.4) + (since == 3.0 ? 0.16 : 0.0) : 0.0;
	turn *= share;
	float c = cos(turn);
	float s = sin(turn);
	mat3 yaw = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));

	if (part == PUPIL) {
		// Loose pupils: they rattle a little with every pose.
		vec3 aim = normalize(toward * yaw);
		float rattle = floor(now + INSTANCE_CUSTOM.x) * 2.4 + CUSTOM0.x * 40.0;
		vec2 off = aim.xy + 0.16 * vec2(sin(rattle), cos(rattle * 1.7));
		off *= min(1.0, 1.0 / max(length(off), 0.001));
		VERTEX.xy += off * CUSTOM0.w * 0.44;
		VERTEX.z += dot(off, off) * CUSTOM0.w * 0.09;
	}
	VERTEX = yaw * (bones * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(yaw * mat3(bones) * NORMAL);
}

void fragment() {
	vec3 n = abs(rest_normal);
	vec2 flat_pos = n.y > max(n.x, n.z) ? rest_pos.xz : (n.x > n.z ? rest_pos.zy : rest_pos.xy);
	vec3 wool = texture(fibers, flat_pos * 1.7).rgb;
	vec3 base = dye;
	if (part == BODY) {
		float around = abs(UV.x - 0.5);
		base = mix(cream, base, smoothstep(0.17, 0.18, around + (wool.r - 0.5) * 0.02));
		// Party hats come with a sash, uncles a vest, aunts a dress and
		// grandmothers a shawl.
		float inside = min(UV.y - band.x, band.y - UV.y);
		if (worn == 2) inside = min(min(UV.y - band.x + 0.13, band.y + 0.03 - UV.y), around - 0.10);
		else if (worn == 3) inside = min(UV.y - band.x + 0.07, band.y + 0.13 - UV.y);
		else if (worn == 4) inside = min(UV.y - band.x + 0.15, band.x + 0.06 + 0.10 * abs(fract(UV.x + 0.5) - 0.5) - UV.y);
		vec2 check = abs(fract(vec2(UV.x * 14.0, UV.y * 18.0)) - 0.5);
		float weave = 0.5 * (step(check.x, 0.25) + step(check.y, 0.25));
		if (worn == 3) weave = step(length(check), 0.24);
		else if (worn == 2) weave = 0.0;
		else if (worn == 4) weave = step(check.x, 0.12);
		vec3 cloth = mix(scrap, scrap_2, weave);
		base = mix(base, cloth, step(0.0, inside));
		float thread = step(abs(inside), 0.007) * step(abs(fract(UV.x * 18.0) - 0.5), 0.29);
		base = mix(base, vec3(0.95, 0.9, 0.75), thread);
	}
	if (part == EYE || part == PUPIL) {
		float glint = smoothstep(0.955, 0.975, dot(NORMAL, normalize(vec3(-0.35, 0.55, 0.75))));
		ALBEDO = base;
		EMISSION = part == EYE ? base * 0.42 : vec3(glint);
		ROUGHNESS = 1.0;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		ALBEDO = base * (0.98 + (wool.r - 0.5) * 0.70 + (wool.g - 0.5) * 0.29) * (1.0 + rim * 0.20);
		ROUGHNESS = 1.0;
	}
}
