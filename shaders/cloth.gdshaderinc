// Shared by the gown's cloths. COLOR is the dye and COLOR.a how open the back
// is. UV runs along and down the cloth in meters. UV2.y is how open the front is.
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap;
// Curly wool, scanned and made to repeat. One tile is 0.45 m.
uniform sampler2D loops : repeat_enable, filter_linear_mipmap_anisotropic;

// The dress-up room can dye gold cloth and pink trimmings another color.
uniform bool dyed = false;
uniform vec3 cloth_dye : source_color;
uniform vec3 trim_dye : source_color;

vec3 redye(vec3 was, vec3 dye, float usual) {
	return dyed ? dye * clamp(max(was.r, max(was.g, was.b)) / usual, 0.0, 1.2) : was;
}

// Threads cross the hole between them. Far away they blend into an even tint.
float weave(vec2 uv, float rate, float girth) {
	vec2 at = uv * rate;
	vec2 blur = max(fwidth(at), vec2(0.001));
	vec2 far = abs(fract(at) - 0.5);
	vec2 line = smoothstep(0.5 - girth - blur * 0.6, 0.5 - girth + blur * 0.6, far);
	line = mix(line, vec2(girth * 2.0), smoothstep(0.35, 0.8, blur));
	return 1.0 - (1.0 - line.x) * (1.0 - line.y);
}

// The direction a row of cloth runs, for threads that catch the light.
vec3 along_cloth(vec3 at, vec3 normal, vec2 uv) {
	vec3 run = dFdx(at) * dFdy(uv.y) - dFdy(at) * dFdx(uv.y);
	run -= normal * dot(run, normal);
	return run * inversesqrt(max(dot(run, run), 1e-16));
}
