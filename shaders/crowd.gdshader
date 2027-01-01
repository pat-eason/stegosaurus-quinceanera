shader_type spatial;
// Background guests. One call per shape and outfit. Their
// poses were recorded from real puppets, twelve a second, into a picture that
// this shader reads. It also turns them, and their pupils, toward trouble.
render_mode diffuse_burley, specular_disabled;

const int BODY = 1;
const int SKIN = 2;
const int ACCENT = 3;
const int CLOTH = 4;
const int EYE = 5;
const int PUPIL = 6;
const int MUZZLE = 7;
const int BUTTON = 8;
const int FRILL = 9;
const int SHOE = 10;
const int CONE = 11;
const int LID = 12;
const int NAIL = 13;
const int SLEEVE = 14;
const int SULK = 7;
const int FOLD = 8;
const int DOZE = 3;
const int POSES = 24; // Per act.
const int GASP = 4; // This act and the next play once, then hold.
const int FAINT = 5;
const int LAUGH = 6;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_scan : repeat_enable, filter_linear_mipmap;
uniform highp sampler2D poses : filter_nearest, repeat_disable;
uniform vec3 skins[10] : source_color;
uniform vec3 accents[10] : source_color;
uniform vec3 cloths[10] : source_color;
uniform vec3 cream : source_color = vec3(0.95, 0.89, 0.77);
uniform int first_row = 0;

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
varying vec3 tint; // How much cream, how open to the light, how much blush.
varying float on_head;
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
	part = int(COLOR.a * 20.0 + 0.5);
	tint = COLOR.rgb;
	on_head = CUSTOM1.w;
	int look = int(INSTANCE_CUSTOM.z + 0.5);
	int palette = look % 10;
	int outfit = look / 10 % 10;
	int style = look / 100;
	// Little ones haven't grown into their heads yet.
	if (outfit == 1 && style == 1 && CUSTOM1.w > 0.0) {
		VERTEX += (VERTEX - vec3(0.0, CUSTOM1.w, 0.0)) * 0.26;
	}
	float luck = fract(INSTANCE_CUSTOM.x * 0.618);
	int felt = (palette + int(INSTANCE_CUSTOM.x) % 4 * 3) % 10;
	// The extra waistcoats use checks, a high bow tie or an open neck.
	worn = outfit == 2 && style > 0 ? 4 + style : outfit;
	scrap = cloths[palette] * (0.86 + 0.28 * luck);
	scrap_2 = mix(scrap, accents[palette], luck < 0.36 ? 0.28 : 0.86);
	dye = COLOR.rgb;
	bool sculpted = part == BODY || part == SKIN || part == SHOE || part == FRILL || part == LID || part == NAIL || part == SLEEVE;
	if (!sculpted) tint = vec3(0.0, 1.0, 0.0);
	if (part == BODY || part == SKIN) dye = skins[felt];
	else if (part == MUZZLE) dye = mix(skins[felt], cream, 0.30);
	else if (part == SHOE) dye = skins[felt] * 0.93;
	else if (part == LID) dye = mix(skins[felt] * 0.82, accents[palette], outfit == 3 ? 0.7 : 0.0);
	else if (part == NAIL) dye = cream;
	else if (part == FRILL || part == CLOTH || part == SLEEVE) dye = scrap;
	else if (part == ACCENT) dye = accents[felt];
	else dye = mix(dye / 12.92, pow((dye + 0.055) / 1.055, vec3(2.4)), step(0.04045, dye));

	// Both hats share a surface. Fold the spare down to a point.
	if (CUSTOM0.w < 0.0) {
		int detail = int(-CUSTOM0.w);
		if (detail == 1) {
			if (style == 1) VERTEX = CUSTOM0.xyz;
			else if (style == 2) {
				VERTEX.xz *= 0.77;
				dye = mix(scrap, cream, 0.28);
			} else if (style == 3) {
				VERTEX.y += VERTEX.x * 0.21;
				dye *= vec3(0.54, 0.48, 0.44);
			}
		} else if (detail == 2 || detail == 3) {
			if (style != 1) VERTEX = CUSTOM0.xyz;
			else {
				if (luck < 0.5) {
					VERTEX.xz *= -1.0;
					NORMAL.xz *= -1.0;
				}
				if (detail == 2) {
					part = CONE;
					dye = mix(scrap, accents[(palette + 3) % 10], 0.85);
				} else dye = cream;
			}
		} else if (detail == 4) {
			if (style == 1) {
				VERTEX.y -= abs(VERTEX.x) * 0.62;
			} else if (style == 2) {
				dye = vec3(0.36, 0.26, 0.24);
				VERTEX.x *= 1.22;
				VERTEX.y += abs(VERTEX.x) * 0.13;
			} else if (style == 3) {
				VERTEX.x *= 0.64;
				VERTEX.y = mix(CUSTOM0.y, VERTEX.y, 0.68);
			}
		} else if (detail == 5) {
			VERTEX.y += (luck - 0.35) * abs(VERTEX.x) * 0.30;
		}
	}
	rest_pos = VERTEX;
	rest_normal = NORMAL;

	vec3 home = MODEL_MATRIX[3].xyz;
	// Let the cast keep the brightest felt in the wide shot.
	float shade = 1.0 - 0.19 * smoothstep(11.0, 20.0, -MODELVIEW_MATRIX[3].z);
	dye *= shade;
	scrap *= shade;
	scrap_2 *= shade;

	float since = now - cause_at - floor(distance(home.xz, cause.xz) * 1.1) - floor(luck * 3.0);
	bool shocked = cause_at >= 0.0 && since >= 0.0 && since < calm_after * (0.26 + luck * 0.94);

	int act = int((shocked ? INSTANCE_CUSTOM.y : INSTANCE_CUSTOM.w) + 0.5);
	float at = shocked ? since : now + INSTANCE_CUSTOM.x;
	if (act == LAUGH) at += INSTANCE_CUSTOM.x; // Laughs fall out of step.
	bool once = act == GASP || act == FAINT;
	at = once && at >= 24.0 ? 12.0 + mod(at, 12.0) : mod(at, 24.0);
	int first = first_row + act * POSES;
	if (part == LID) {
		// Lids carry the mood, and blink now and then.
		float drop = 0.02 + 0.34 * luck;
		if (outfit == 4) drop += 0.16;
		if (act == SULK || act == FOLD) drop = 0.55;
		else if (act == DOZE) drop = mix(0.5, 1.45, min(1.0, mod(at, 24.0) / 14.0));
		else if (act == LAUGH) drop = 1.35;
		else if (act == GASP) drop = at < 2.0 ? 1.4 : -0.45;
		else if (act == FAINT) drop = 1.45;
		if (mod(floor(now) + floor(luck * 91.0), 41.0) < 1.0) drop = 1.4;
		vec3 from = VERTEX - CUSTOM0.xyz;
		float cd = cos(drop);
		float sd = sin(drop);
		VERTEX = CUSTOM0.xyz + vec3(from.x, from.y * cd + from.z * sd, from.z * cd - from.y * sd);
		NORMAL = vec3(NORMAL.x, NORMAL.y * cd + NORMAL.z * sd, NORMAL.z * cd - NORMAL.y * sd);
	}
	// Brows shoot up with a fright, and the scowl goes out of them.
	if (CUSTOM0.w < -4.5 && CUSTOM0.w > -5.5 && (act == GASP || act == LAUGH || act == 2)) {
		VERTEX.y += 0.014 + (0.085 - abs(VERTEX.x)) * (act == GASP ? 0.55 : 0.25);
	}
	mat4 bones = skin_at(CUSTOM1, first + int(at));
	float between = fract(at);
	if (between > 0.001) { // Only when players choose smooth motion.
		int next = int(at) + 1;
		bones = bones * (1.0 - between) + skin_at(CUSTOM1, first + (next < POSES ? next : (once ? 12 : 0))) * between;
	}

	// Where the trouble is, as this guest sees it.
	vec3 toward = transpose(mat3(MODEL_MATRIX)) * ((shocked ? cause : interest) - home - vec3(0.0, 0.7, 0.0));
	float turn = clamp(atan(-toward.x, -toward.z), -2.2, 2.2);
	float share = shocked ? 0.82 * min(1.0, since * 0.4) + (floor(since) == 3.0 ? 0.16 : 0.0) : 0.0;
	turn *= share;
	float c = cos(turn);
	float s = sin(turn);
	mat3 yaw = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));

	if (part == PUPIL) {
		// Loose pupils: they rattle a little with every pose.
		vec3 aim = normalize((toward * yaw) * mat3(bones));
		float rattle = floor(now + INSTANCE_CUSTOM.x) * 2.4 + CUSTOM0.x * 40.0;
		vec2 off = aim.xy + 0.16 * vec2(sin(rattle), cos(rattle * 1.7));
		off *= min(1.0, 1.0 / max(length(off), 0.001));
		VERTEX.xy += off * CUSTOM0.w * 0.44;
		VERTEX.z += dot(off, off) * CUSTOM0.w * 0.11;
	}
	VERTEX = yaw * (bones * vec4(VERTEX, 1.0)).xyz;
	// Compress the shoe soles and the back of a wide skirt on landing.
	if (act == FAINT || act == LAUGH) VERTEX.y = max(0.0, VERTEX.y);
	NORMAL = normalize(yaw * mat3(bones) * NORMAL);
}

void fragment() {
	vec3 n = abs(rest_normal);
	vec2 flat_pos = n.y > max(n.x, n.z) ? rest_pos.xz : (n.x > n.z ? rest_pos.zy : rest_pos.xy);
	vec3 wool = texture(fibers, flat_pos * 1.7).rgb;
	float grain = texture(wool_scan, flat_pos * 2.6).r - 0.5;
	vec3 base = dye;
	if (part == BODY) {
		float around = atan(rest_pos.x, -rest_pos.z) / TAU + 0.5;
		float front = abs(around - 0.5);
		float y = rest_pos.y;
		float bib = 0.095 - front;
		base = mix(base, cream, tint.r);
		float top = 0.56;
		float hem = 0.21;
		if (worn == 2 || worn == 5) top = min(0.58, 0.39 + 2.1 * front);
		if (worn == 7) top = 0.52;
		if (worn == 3) hem = 0.08;
		if (worn == 4) hem = 0.37 + front * 0.3;
		float edge = min(top - y, y - hem);
		vec2 check = abs(fract(vec2(around * 16.0, y * 14.0)) - 0.5);
		float weave = 0.5 * (step(check.x, 0.25) + step(check.y, 0.25));
		if (worn == 2 || worn == 7) weave = max(step(edge, 0.022), step(front, 0.008));
		else if (worn == 4) weave = step(check.x, 0.14);
		else if (worn == 3) {
			weave = step(dot(check, check), 0.030);
			if (y < 0.12 || abs(y - 0.34) < 0.02) weave = 1.0;
			else if (y < 0.17 || abs(y - 0.34) < 0.042) weave = 0.0;
		}
		if (y < hem) base = scrap * 0.64;
		base = mix(base, mix(scrap, scrap_2, weave), step(0.0, edge));
		float thread = step(abs(edge), 0.008) * step(abs(fract(around * 24.0) - 0.5), 0.3);
		if (y > top) thread = max(thread, step(abs(bib), 0.008) * step(fract(y * 18.0), 0.55));
		base = mix(base, cream, thread);
		if ((worn == 2 || worn == 6) && abs(y - 0.54) < 0.024 + front * 0.42 && front < 0.082) base = scrap_2;
	} else if (part == SKIN) {
		base = mix(base, cream, tint.r);
		base = mix(base, vec3(0.90, 0.26, 0.30), tint.b * (worn == 3 || worn == 4 ? 0.62 : 0.30));
		// Estela's family stitch, up over the dome.
		if (on_head > 0.0 && abs(rest_pos.x) < 0.0045 && rest_pos.y > on_head * 0.0 && tint.r < 0.1 && rest_normal.y > 0.45 && fract((rest_pos.y - rest_pos.z) * 26.0) < 0.6) base = cream;
	} else if (part == CONE) {
		base = mix(base, cream, step(abs(UV.y - 0.35), 0.034));
	} else if (part == MUZZLE) {
		if ((worn == 3 || worn == 4) && abs(UV.x) > 0.72) base = mix(base, vec3(0.92, 0.19, 0.21), 0.56);
	} else if (part == BUTTON) {
		vec2 d = abs(UV);
		if (abs(d.x - d.y) < 0.18 && max(d.x, d.y) < 0.5) base *= 0.10;
	} else if (part == FRILL) {
		base = mix(scrap_2, base, tint.r);
	}
	if (part == EYE || part == PUPIL) {
		vec2 fleck = UV - vec2(0.29, 0.32);
		float glint = 1.0 - smoothstep(0.018, 0.085, dot(fleck, fleck));
		ALBEDO = base;
		EMISSION = part == EYE ? base * 0.30 : vec3(glint);
		ROUGHNESS = 1.0;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		float open = mix(0.34, 1.0, smoothstep(0.1, 0.95, tint.g));
		ALBEDO = base * (1.06 + grain * 0.95 + (wool.g - 0.5) * 0.16) * (1.0 + rim * 0.28) * mix(vec3(1.0, 0.86, 0.84) * open, vec3(1.0), open);
		ROUGHNESS = 1.0;
	}
}
