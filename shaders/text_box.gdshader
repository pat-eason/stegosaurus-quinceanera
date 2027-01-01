shader_type canvas_item;
// The felt edge of a text box, cut again a little differently for each pose, like a
// puppet film shot on twos. Only the patch has this. The words on it stay still.

uniform float much = 0.9; // In pixels.

void vertex() {
	float pose = mod(floor(TIME * 12.0), 64.0);
	vec2 p = VERTEX * 0.055;
	vec2 a = vec2(sin(pose * 2.4 + p.x * 1.3 + p.y * 2.1), cos(pose * 3.9 + p.y * 1.7 - p.x * 0.9));
	vec2 b = vec2(sin(pose * 5.3 + p.y * 3.7 - p.x * 2.9), cos(pose * 1.7 + p.x * 4.1 + p.y * 2.3));
	VERTEX += (a * 0.6 + b * 0.4) * much;
}
