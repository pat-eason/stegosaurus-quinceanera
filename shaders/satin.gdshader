shader_type spatial;
// Satin and ribbon. COLOR is the dye, COLOR.a how open the back is.
// UV runs along and down the cloth in meters. UV2.x is 1 for matte ribbon,
// UV2.y how open the front is.
render_mode cull_disabled;

uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;

varying vec3 across;
varying vec3 sheen;
varying float gather;

void vertex() {
	// The lining grows from a small ring to a wide hem.
	float lining = 1.0 - smoothstep(0.05, 0.25, abs(UV2.x - 0.6));
	gather = 0.0;
	if (lining > 0.0) {
		float turn = UV.x / (0.82 + 2.36 * UV.y);
		gather = lining * sin(TAU * turn * 16.0 + 0.6 * sin(TAU * turn * 5.0));
	}
}

void fragment() {
	float ribbon = smoothstep(0.7, 1.0, UV2.x);
	float open = FRONT_FACING ? UV2.y : COLOR.a;
	// Follow a row of cloth around each fold.
	vec3 row = (dFdx(VERTEX) * dFdy(UV.y) - dFdy(VERTEX) * dFdx(UV.y)) * 1024.0;
	row -= NORMAL * dot(row, NORMAL);
	across = row * inversesqrt(max(dot(row, row), 1e-8));
	NORMAL = normalize(NORMAL + across * gather * 0.40);

	vec2 yarn = UV * vec2(255.0, mix(205.0, 28.0, ribbon));
	vec2 fade = 1.0 - smoothstep(vec2(0.18), vec2(0.5), fwidth(yarn));
	vec2 weave = cos(TAU * yarn) * fade;
	float nap = texture(fibers, UV * vec2(4.2, mix(1.7, 0.55, ribbon))).r - 0.5;
	float thread = 1.0 + dot(weave, vec2(0.045, 0.055 + 0.055 * ribbon)) + nap * 1.25;
	vec3 dye = COLOR.rgb * mix(vec3(0.39, 0.28, 0.36), vec3(1.0), open);
	vec3 cloth = dye * vec3(0.94, mix(1.25, 0.99, smoothstep(0.08, 0.40, dye.g)), 0.95) + vec3(0.01, 0.002, 0.005);
	vec3 tape = dye * vec3(1.01, 0.88, 1.16) + vec3(0.04, 0.035, 0.04);
	// A narrow woven edge on both sides of the ribbon.
	float border = abs(abs(UV.y - 0.5) - 0.42);
	float width = max(fwidth(UV.y), 0.006);
	float trim = 1.0 - smoothstep(0.0, 0.03 + width, border);
	tape *= 1.0 + 0.35 * trim * (1.0 - smoothstep(0.02, 0.10, width));
	ALBEDO = mix(cloth, tape, ribbon) * thread * (1.0 + 0.21 * gather);
	sheen = mix(dye * 0.85 + vec3(0.05, 0.06, 0.06), dye * 0.12 + vec3(0.09, 0.08, 0.055), ribbon);
	sheen *= open * thread * (1.0 - 0.45 * smoothstep(0.16, 0.85, length(fwidth(NORMAL))));
	ROUGHNESS = mix(0.72, 0.93, ribbon);
	SPECULAR = 0.12;
	AO = mix(0.52, 1.0, open);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 light = LIGHT_COLOR * (ATTENUATION / PI);
	DIFFUSE_LIGHT += light * (0.05 + max(nl, 0.0) * 0.92);
	// Broad along the fold, narrow across it.
	vec3 half_way = normalize(VIEW + LIGHT);
	float tilt = dot(across, half_way);
	float facing = clamp(dot(NORMAL, half_way), 0.0, 1.0);
	float silk = facing * facing / (1.0 + 10.0 * tilt * tilt);
	SPECULAR_LIGHT += light * sheen * SPECULAR_AMOUNT * silk * silk * smoothstep(-0.1, 0.55, nl);
}
