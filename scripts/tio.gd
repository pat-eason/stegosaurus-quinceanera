class_name Tio
extends Puppet
## Tío Ankylosaurus: a snoozy baker under a quilted shell, with a pompom tail.

const BROWN := Color("c98d55")
const CREAM := Color("f3e3c4")

var asleep := false

var _clock := 0.0


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.26, 0.10))
	bone("chest", "hips", Vector3(0, 0.27, -0.10))
	bone("neck", "chest", Vector3(0, 0.29, -0.24))
	bone("head", "neck", Vector3(0, 0.33, -0.33))
	var tail := chain("tail", "hips", [Vector3(0, 0.22, 0.30), Vector3(0.09, 0.21, 0.42), Vector3(0.21, 0.21, 0.47), Vector3(0.33, 0.22, 0.42)])
	var legs := {"leg_fl": Vector3(-0.28, 0.20, -0.18), "leg_fr": Vector3(0.28, 0.20, -0.18),
		"leg_bl": Vector3(-0.29, 0.20, 0.20), "leg_br": Vector3(0.29, 0.20, 0.20)}
	for leg: String in legs:
		bone(leg, "chest" if leg[4] == "f" else "hips", legs[leg])
	for side: int in [-1, 1]:
		bone("moustache%d" % side, "head", Vector3(0.025 * side, 0.30, -0.50))
	bone("hat", "head", Vector3(0.0, 0.46, -0.32))
	bone("hat_top", "hat", Vector3(0.0, 0.54, -0.31))
	finish_bones()

	var felt := Felt.material(BROWN)
	var smooth := Felt.material(BROWN, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(BROWN, CREAM, Vector2(0.68, 0.76), Felt.Pattern.GINGHAM, CREAM, Color("d2553f"))
	tube([
		[Vector3(0, 0.33, -0.36), 0.10, 0.09], [Vector3(0, 0.27, -0.24), 0.15, 0.12],
		[Vector3(0, 0.22, -0.08), 0.27, 0.12], [Vector3(0, 0.22, 0.10), 0.29, 0.12],
		[Vector3(0, 0.21, 0.26), 0.19, 0.11], [Vector3(0.09, 0.20, 0.42), 0.085, 0.08],
		[Vector3(0.21, 0.21, 0.47), 0.06, 0.06], [Vector3(0.33, 0.22, 0.42), 0.05, 0.05],
	], ["head", "neck", "chest", "hips", "tail1", "tail2", "tail3", "tail4"], body, 24)

	_build_shell()
	_build_head(felt, smooth, cream)

	for leg: String in legs:
		var side := -1 if leg.ends_with("l") else 1
		var thigh := holder(leg)
		Felt.add(thigh, Felt.pill(0.085, 0.24), smooth, Vector3(0.03 * side, -0.07, 0), Vector3.ONE, Vector3(0, 0, 18 * side))
		Felt.add(thigh, Felt.ball(0.095), smooth, Vector3(0.06 * side, -0.155, -0.02), Vector3(1.05, 0.5, 1.2))
		for toe in 3:
			Felt.add(thigh, Felt.ball(0.03), cream, Vector3(0.06 * side + (toe - 1) * 0.055, -0.17, -0.115))
		Felt.button(thigh, Vector3(0.095 * side, 0.02, -0.01), Vector3(-15, 0, -58 * side), 0.055, Color("4fa7a3"))

	# Pompom club, with ribbon ends.
	var club := holder("tail4")
	var gold := Felt.material(Color("f0a93a"))
	for side: int in [-1, 1]:
		Felt.add(club, Felt.ball(0.095), gold, Vector3(0.07, 0.03, -0.03 + 0.055 * side), Vector3(1.15, 0.85, 0.85))
	Felt.stitch_ring(club, Vector3(0.07, 0.03, -0.03), 0.108, 14, Vector3(0.032, 0.012, 0.012))
	for side: int in [-1, 1]:
		Felt.add(club, Felt.leaf(0.035, 0.16, 0.01), Felt.material(Color("d2553f"), false),
			Vector3(-0.03, 0.06, 0), Vector3.ONE, Vector3(50 * side, 0, 10))
	# A kerchief at the neck, tied at the front.
	var scarf := holder("neck")
	var brick := Felt.patterned(Felt.Pattern.DOTS, Color("af493b"), CREAM, 14.0)
	Felt.add(scarf, Felt.hoop(0.115, 0.185), brick, Vector3(0, -0.02, 0.0), Vector3(1.05, 0.7, 0.9), Vector3(70, 0, 0))
	flop("tail1", "tail4", 0.1, 1.8, 0.3, 0.2)
	flop("neck", "head", 0.15, 2.4, 0.3, 0.3, SkeletonModifier3D.BONE_DIRECTION_MINUS_Z)
	for side: int in [-1, 1]:
		flop("moustache%d" % side, "moustache%d" % side, 0.13, 0.9, 0.15, 0.35,
			SkeletonModifier3D.BONE_DIRECTION_PLUS_X if side > 0 else SkeletonModifier3D.BONE_DIRECTION_MINUS_X)
	merge_parts()
	flop("hat", "hat_top", 0.12, 1.2, 0.18, 0.15, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)


func pose(delta: float) -> void:
	_clock += delta
	# Nodding off: the head sinks a little further with every snore.
	var nod := sin(_clock * 2.6) * 0.14 - 0.42 if asleep else sin(_clock * 1.1) * 0.05
	turn("neck", Vector3(nod, sin(_clock * 0.7) * 0.10 if not asleep else 0.0, 0))
	for eye in eyes:
		eye.droop = 1.05 if asleep else 0.2


func _build_shell() -> void:
	var shell := holder_at_origin("hips")
	var quilt := Felt.patterned(Felt.Pattern.QUILT, Color("8a5a40"), Color("d2553f"), 6.2, false, Color("4fa7a3"))
	Felt.add(shell, Felt.lathe([Vector2(0.0, 0.235), Vector2(0.10, 0.225), Vector2(0.19, 0.19), Vector2(0.265, 0.13),
		Vector2(0.315, 0.05), Vector2(0.325, 0.0)], 0, 0.0, 32), quilt, Vector3(0, 0.25, 0.04), Vector3(1.0, 1.0, 1.05))
	var edge := Felt.hoop(0.295, 0.35)
	Felt.add(shell, edge, Felt.material(Color("6d4231"), false), Vector3(0, 0.25, 0.04), Vector3(1, 1.1, 1.05))
	Felt.stitch_ring(shell, Vector3(0, 0.27, 0.04), 0.335, 34, Vector3(0.05, 0.013, 0.013), true)
	# Stuffed spikes round the rim, and buttons quilted into the back.
	var cream := Felt.material(CREAM, false)
	var spike := Felt.lathe([Vector2(0.0, 0.115), Vector2(0.014, 0.105), Vector2(0.032, 0.05), Vector2(0.04, 0.0)], 0, 0.0, 10)
	for i in 11:
		var angle := TAU * (i + 0.5) / 11
		if cos(angle) < -0.80: # Leave room for his head.
			continue
		Felt.add(shell, spike, cream, Vector3(sin(angle) * 0.335, 0.265, 0.04 + cos(angle) * 0.35), Vector3.ONE,
			Vector3(rad_to_deg(cos(angle)) * 1.05, 0, -rad_to_deg(sin(angle)) * 1.05))
	for spot: Vector3 in [Vector3(0, 0.487, 0.04), Vector3(0.16, 0.445, -0.07), Vector3(-0.16, 0.445, -0.07),
			Vector3(0.16, 0.445, 0.16), Vector3(-0.16, 0.445, 0.16)]:
		Felt.button(shell, spot, Vector3(rad_to_deg(spot.z - 0.04) * 1.9, 0, -rad_to_deg(spot.x) * 1.9), 0.045, Color("f3b63f"))


func _build_head(felt: Material, smooth: Material, cream: Material) -> void:
	var head := holder("head")
	Felt.add(head, Felt.ball(0.135), felt, Vector3(0, 0.02, -0.03), Vector3(1.12, 0.85, 1.0))
	Felt.add(head, Felt.ball(0.105), smooth, Vector3(0, -0.02, -0.13), Vector3(1.25, 0.72, 0.95))
	Felt.add(head, Felt.ball(0.09), cream, Vector3(0, -0.065, -0.11), Vector3(1.2, 0.5, 1.0))
	Felt.add(head, Felt.ball(0.042), Felt.material(Color("d2553f"), false), Vector3(0, 0.01, -0.235), Vector3(1.2, 0.85, 0.7))
	for side: int in [-1, 1]:
		var eye := add_eye(head, Vector3(0.078 * side, 0.085, -0.10), [0.07, 0.058][(side + 1) / 2], Vector3(0.15, -0.2 * side, 0))
		eye.add_lid(smooth, 0.2, -0.12 * side)
		Felt.add(head, Felt.pill(0.016, 0.10), Felt.material(Color("55352a"), false),
			Vector3(0.082 * side, 0.172, -0.13), Vector3.ONE, Vector3(0, 0, 90 - 16 * side))
		# Half a moustache, on its own bone.
		var half := holder("moustache%d" % side)
		var hair := Felt.material(Color("55352a"))
		# The leaf stands along Y; lay each half out sideways and a little down.
		# Three stuffed sausages that sag, then curl up at the tip.
		for lock: Array in [[0.045, 0.0, 0.040, 1.25], [0.105, -0.022, 0.034, 1.35], [0.155, -0.012, 0.022, 2.0]]:
			Felt.add(half, Felt.pill(lock[2], lock[2] * 3.4), hair, Vector3((lock[0] - 0.03) * side, lock[1], -0.012),
				Vector3.ONE, Vector3(0, 0, rad_to_deg(lock[3]) * side))
	# A baker's hat that can't quite stay up.
	var white := Felt.material(Color("fff8ea"), false)
	var band := holder("hat")
	Felt.add(band, Felt.lathe([Vector2(0.088, 0.075), Vector2(0.088, -0.01)]), Felt.patterned(Felt.Pattern.STRIPES, Color("fff8ea"), Color("d2553f"), 22.0))
	Felt.stitch_ring(band, Vector3(0, 0.02, 0), 0.09, 18, Vector3(0.025, 0.009, 0.009), false, Color("d2553f"))
	var puff := holder("hat_top")
	for i in 6:
		var angle := TAU * i / 6
		Felt.add(puff, Felt.ball(0.066), white, Vector3(sin(angle) * 0.068, 0.035, cos(angle) * 0.068))
	Felt.add(puff, Felt.ball(0.085), white, Vector3(0, 0.065, 0))
