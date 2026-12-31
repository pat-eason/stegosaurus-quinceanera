class_name Tio
extends Relative
## Tío Ankylosaurus carries his own pillow and wears his sleep mask to the party.

const BROWN := Color("c98d55")
const COCOA := Color("432b25")
const TEAL := Color("24586b")
const HEAD := Vector3(0, 0.713, -0.10)
const MASK := Vector3(0, 0.222, -0.015)
const TAIL: Array[Vector3] = [Vector3(0, 0.235, 0.15), Vector3(0.05, 0.18, 0.28),
	Vector3(0.18, 0.18, 0.29), Vector3(0.314, 0.234, 0.17)]

var asleep := false


func _ready() -> void:
	# Shorter legs than the other relatives. The front paws are the ends of the arms.
	bone("hips", "", Vector3(0, 0.27, 0))
	bone("chest", "hips", Vector3(0, 0.51, 0))
	bone("neck", "chest", Vector3(0, 0.61, -0.05))
	bone("head", "neck", HEAD)
	bone("jaw", "head", HEAD)
	chain("tail", "hips", TAIL)
	for side: int in [-1, 1]:
		var suffix := "l" if side < 0 else "r"
		bone("leg_b" + suffix, "hips", Vector3(0.119 * side, 0.23, 0))
		bone("arm%d_1" % side, "chest", Vector3(0.204 * side, 0.53, -0.042))
		bone("arm%d_2" % side, "arm%d_1" % side, Vector3(0.228 * side, 0.39, -0.055))
		bone("leg_f" + suffix, "arm%d_2" % side, Vector3(0.228 * side, 0.29, -0.055))
		bone("moustache%d" % side, "head", HEAD + Vector3(0.012 * side, 0.005, -0.195))
	bone("hat", "head", HEAD + Vector3(0, 0.15, -0.015))
	bone("hat_top", "hat", HEAD + Vector3(0, 0.376, -0.015))
	bone("mask", "head", HEAD + MASK)
	finish_bones()

	var smooth := Felt.material(BROWN, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(BROWN, CREAM, Vector2(0.098, 0.175),
		Felt.Pattern.GINGHAM, Color("c3473d"), CREAM)
	tube([[Vector3(0, 0.68, -0.038), 0.09, 0.09], [Vector3(0, 0.60, -0.022), 0.137, 0.13],
		[Vector3(0, 0.50, -0.008), 0.207, 0.17], [Vector3(0, 0.37, 0), 0.233, 0.199],
		[Vector3(0, 0.265, 0), 0.217, 0.185], [Vector3(0, 0.165, 0), 0.10, 0.10],
		[Vector3(0, 0.15, 0), 0.005, 0.005]], ["head", "neck", "chest", "hips"], body, 22)
	tube([[TAIL[0], 0.12, 0.10], [TAIL[1], 0.075, 0.075], [TAIL[2], 0.054, 0.054],
		[TAIL[3], 0.05, 0.05]], ["tail1", "tail2", "tail3", "tail4"], smooth, 14, 3)
	_build_shell()
	_build_head(Felt.material(BROWN), smooth, cream)
	_build_hat()
	_build_club(cream)
	for side: int in [-1, 1]:
		var suffix := "l" if side < 0 else "r"
		_build_leg("leg_b" + suffix, smooth, cream)
		var arm: Array[String] = ["arm%d_1" % side, "arm%d_2" % side, "leg_f" + suffix]
		noodle(arm, Vector3(0.228 * side, 0.26, -0.055), 0.055, smooth)
		var hand := holder(arm[2])
		Felt.add(hand, Felt.ball(0.065), smooth, Vector3(0, -0.044, 0), Vector3(1, 1.16, 0.82))
		for i in range(-1, 2):
			Felt.add(hand, Felt.ball(0.021), cream, Vector3(i * 0.037, -0.10 + abs(i) * 0.011, -0.018))
		Felt.button(holder(arm[0]), Vector3(0.033 * side, 0, -0.042), Vector3(-62, 0, -32 * side), 0.044, Color("4fa7a3"))
		flop("leg_b" + suffix, "leg_b" + suffix, 0.22, 6.0, 0.58, 0.35, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
		flop(arm[2], arm[2], 0.1, 2.7, 0.38, 0.22, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	_build_pillow()
	flop("tail1", "tail4", 0.1, 2.2, 0.4, 0.2)
	for side: int in [-1, 1]:
		# Keep a sudden drag across the board from flipping a curl over his eyes.
		var spring := _springs.setting_count
		flop("moustache%d" % side, "moustache%d" % side, 0.13, 1.5, 0.28, 0.2,
			SkeletonModifier3D.BONE_DIRECTION_PLUS_X if side > 0 else SkeletonModifier3D.BONE_DIRECTION_MINUS_X)
		_springs.set_center_from(spring, SpringBoneSimulator3D.CENTER_FROM_BONE)
		_springs.set_center_bone_name(spring, "head")
	flop("hat_top", "hat_top", 0.06, 2.4, 0.37, 0.12, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()


func act(delta: float) -> void:
	var breath := sin(clock * 2.6)
	var lids := 0.0
	var rise := 0.0
	aim_arm(-1, 0.77, 0.31, 0.40, 1.36)
	aim_arm(1, 0.18, 0.24, 0.28)
	match mood:
		Mood.WAITING:
			lids = smoothstep(0.89, 0.99, -cos(clock * 1.55))
			rise = -0.012 + breath * 0.012
			aim("chest", Vector3(-0.17, 0, 0))
			aim("neck", Vector3(0.42 + breath * 0.055, 0, 0.12))
			aim("hat", Vector3(0.02, 0, 0.39))
		Mood.MET:
			rise = absf(sin(clock * 5.0)) * 0.033 - 0.024
			aim("hips", Vector3.ZERO)
			aim("neck", Vector3(0.16, 0, 0))
			aim("hat", Vector3(-0.28, 0, 0))
			aim_arm(1, 0.44, 2.12, 0.21, -0.97 + sin(clock * 6.0) * 0.17)
		Mood.UNMET:
			var way := toward_cause()
			if not way:
				way = Vector3.RIGHT
			lids = 0.34
			rise = -0.07
			aim("chest", lean(way, 0.32 + 0.06 * breath))
			aim("neck", lean(way, 0.23) + Vector3(0.18, -way.x * 0.3, 0))
			aim("hat", lean(way, 0.30))
			aim_arm(1, 0.3, 0.09, 0.0)
		Mood.LIMP:
			lids = 0.84
			rise = -0.18
			aim("hips", Vector3.ZERO)
			aim("chest", Vector3(-0.31, 0, 0.04))
			aim("neck", Vector3(0.20, 0, 0.86))
			aim("hat", Vector3(0.42, 0, 0.45))
			aim_arm(1, 0.35, 0.42, 0.0)
	if asleep:
		rise = -0.14
		aim("chest", Vector3(-0.14, 0, 0.12))
		aim("neck", Vector3(0.13 + 0.1 * breath, global_basis.z.normalized().x * 0.72, 0.42))
		aim("hat", Vector3(0.02, 0, 0.1))
		aim_arm(1, 0.18, 0.18, 0.16)
		aim("jaw", Vector3.ZERO)
	for eye in eyes:
		eye.visible = not asleep
		eye.droop = lids

	# Fold at the belly so both feet stay planted.
	var chest := skeleton.find_bone("chest")
	var offset := Vector3(0, rise, 0)
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(
		skeleton.get_bone_rest(chest).origin + offset, 1.0 - exp(-EAGERNESS * delta)))
	var mask := Vector3(0, 0.108, -0.092) if asleep else MASK
	skeleton.set_bone_pose_position(skeleton.find_bone("mask"), mask)


func _build_pillow() -> void:
	var pillow := Node3D.new()
	holder("arm-1_1").add_child(pillow)
	pillow.position = Vector3(0.015, -0.147, 0.047)
	pillow.rotation_degrees = Vector3(-126, 0, 15)
	var cushion := Felt.lathe([Vector2(0, 0.07), Vector2(0.092, 0.065), Vector2(0.121, 0.045),
		Vector2(0.136, 0.012), Vector2(0.136, 0)], 4, -0.024, 24)
	for angle: int in [0, 180]:
		Felt.add(pillow, cushion, Felt.material(Color("d6efea"), false), Vector3.ZERO, Vector3.ONE, Vector3(angle, 0, 0))
		Felt.add(pillow, cushion, Felt.material(Color("e35052"), false), Vector3.ZERO, Vector3(1.045, 0.39, 1.045), Vector3(angle, 0, 0))


func _build_leg(leg: String, smooth: Material, cream: Material) -> void:
	var side := -1 if leg.ends_with("l") else 1
	var thigh := holder(leg)
	# Gather the stuffing at the ankle, with a plump shoulder for the button.
	var stuffing := Felt.lathe([Vector2(0, 0.074), Vector2(0.06, 0.054), Vector2(0.086, 0.01),
		Vector2(0.083, -0.05), Vector2(0.059, -0.105), Vector2(0.066, -0.15)], 0, 0.0, 16)
	Felt.add(thigh, stuffing, smooth, Vector3(0.012 * side, 0, 0), Vector3(1, 1.22, 1), Vector3(0, 0, 12 * side))
	Felt.button(thigh, Vector3(0.08 * side, 0.032, -0.044), Vector3(-38, 0, -52 * side), 0.049, Color("4fa7a3"))
	var stitch := Felt.pill(0.005, 0.024)
	stitch.radial_segments = 5
	stitch.rings = 1
	for i in 3:
		var seam := Vector3((0.101 - 0.004 * i) * side, -0.047 - 0.027 * i, -0.032)
		Felt.add(thigh, stitch, cream, seam, Vector3.ONE, Vector3(90, 21 * side, 0))
	var paw := Vector3(0.048 * side, -0.177, -0.044)
	Felt.add(thigh, Felt.ball(0.091), smooth, paw, Vector3(1.04, 0.59, 1.18))
	for toe in range(-1, 2):
		Felt.add(thigh, Felt.ball(0.031), cream, paw + Vector3(0.056 * toe, -0.022, -0.099 + 0.019 * abs(toe)),
			Vector3(0.96, 1, 1.18), Vector3(0, -18 * toe, 0))


func _build_club(cream: Material) -> void:
	# Two cushions across the end of the tail, bound together at the waist.
	var club := Node3D.new()
	holder("tail4").add_child(club)
	club.rotation_degrees.y = -45
	var pad := Felt.lathe([Vector2(0, 0.066), Vector2(0.056, 0.057), Vector2(0.078, 0.032),
		Vector2(0.082, 0), Vector2(0.078, -0.035), Vector2(0.055, -0.059), Vector2(0, -0.066)], 0, 0.0, 16)
	var point := Felt.lathe([Vector2(0, 0.061), Vector2(0.013, 0.053), Vector2(0.033, 0)], 0, 0.0, 10)
	var stitches: Array[Transform3D] = []
	for side: int in [-1, 1]:
		var at := Vector3(0, 0, 0.052 * side)
		var leather := Felt.material(Color("865139") if side < 0 else Color("b97a48"), false)
		Felt.add(club, pad, leather, at, Vector3(0.91, 1, 1))
		Felt.add(club, point, cream, at + Vector3(0, 0.049, 0.032 * side), Vector3.ONE, Vector3(30 * side, 0, 0))
		for i in range(-5, 6):
			var angle := i * PI / 8
			var place := at + Vector3(sin(angle) * 0.074, 0, cos(angle) * side * 0.081)
			stitches.append(Transform3D(Basis(Vector3.BACK, PI / 2), place))
	Felt.stitches(club, stitches, Vector3(0.033, 0.009, 0.009))
	Felt.add(club, Felt.hoop(0.04, 0.076), Felt.material(Color("bc4134"), false),
		Vector3.ZERO, Vector3(0.94, 1, 0.86), Vector3(90, 0, 0))


func _build_shell() -> void:
	var shell := Node3D.new()
	holder("hips").add_child(shell)
	shell.rotation_degrees.x = 64
	shell.position = Vector3(0, 0.069, -0.094)
	var quilt := Felt.patterned(Felt.Pattern.QUILT, Color("8a5a40"), Color("d2553f"),
		6.0, false, Color("4fa7a3")).duplicate()
	quilt.set_shader_parameter(&"pattern_on_uv", true)
	# Six stuffed panels, pulled in where the buttons meet the seams.
	var dome := Felt.lathe([Vector2(0, 0.23), Vector2(0.075, 0.251), Vector2(0.13, 0.222),
		Vector2(0.153, 0.191), Vector2(0.204, 0.19), Vector2(0.26, 0.15), Vector2(0.278, 0.109),
		Vector2(0.282, 0.085), Vector2(0.304, 0.068), Vector2(0.314, 0.0)], 6, -0.018, 48)
	Felt.add(shell, dome, quilt, Vector3(0, 0.25, 0.01), Vector3(1, 1, 0.91))
	# A second layer of batting closes the shell on the shoulder side.
	var lining := Felt.lathe([Vector2(0, 0.074), Vector2(0.2, 0.064), Vector2(0.28, 0.032),
		Vector2(0.314, 0)], 0, 0, 36)
	Felt.add(shell, lining, quilt, Vector3(0, 0.25, 0.01), Vector3(1, 1, 0.91), Vector3(180, 0, 0))
	var edge := Felt.hoop(0.28, 0.344)
	Felt.add(shell, edge, Felt.material(Color("6d4231"), false), Vector3(0, 0.25, 0.01), Vector3(1, 1.1, 0.91))
	var stitches: Array[Transform3D] = []
	for i in 32:
		var angle := TAU * i / 32
		var at := Vector3(sin(angle) * 0.342, 0.25, 0.01 + cos(angle) * 0.311)
		stitches.append(Transform3D(Basis(Vector3.BACK, PI / 2), at))
	Felt.stitches(shell, stitches, Vector3(0.044, 0.012, 0.012))
	var cream := Felt.material(CREAM, false)
	var spike := Felt.lathe([Vector2(0, 0.106), Vector2(0.016, 0.095), Vector2(0.036, 0.046), Vector2(0.044, 0)], 0, 0.0, 10)
	for degrees: int in [-131, -94, -57, -22, 8, 86, 125]:
		var angle := deg_to_rad(degrees)
		Felt.add(shell, spike, cream, Vector3(sin(angle) * 0.32, 0.273, 0.01 + cos(angle) * 0.292),
			Vector3.ONE, Vector3(50, degrees, 0))
	Felt.button(shell, Vector3(0, 0.498, 0.01), Vector3.ZERO, 0.045, Color("e2a443"))
	for i: int in [0, 1, 2, 4, 5]:
		var angle := TAU * i / 6
		Felt.button(shell, Vector3(sin(angle) * 0.154, 0.454, 0.01 + cos(angle) * 0.14),
			Vector3(24, 60 * i, 0), 0.038, Color("e2a443"))


func _build_head(felt: Material, smooth: Material, cream: Material) -> void:
	var head := holder("head")
	Felt.add(head, Felt.ball(0.146), felt, Vector3(0, 0.028, -0.036), Vector3(1.14, 0.92, 0.96))
	Felt.add(head, Felt.ball(0.105), smooth, Vector3(0, -0.012, -0.124), Vector3(1.31, 0.73, 0.86))
	Felt.add(holder("jaw"), Felt.ball(0.09), cream, Vector3(0, -0.073, -0.119), Vector3(1.29, 0.51, 0.88))
	Felt.add(head, Felt.ball(0.032), Felt.material(Color("d2553f"), false), Vector3(0, 0.041, -0.205), Vector3(1.2, 0.87, 0.78))
	var hair := Felt.material(COCOA, false)
	for side: int in [-1, 1]:
		var at := Vector3(0.078 * side, 0.107, -0.112)
		var eye := add_eye(head, at, 0.073, Vector3(0.26, -0.16 * side, 0))
		eye.add_lid(smooth, 0.0, -0.08 * side)
		# A single sweep of felt from under the nose to a turned-in tip.
		tube([
			[HEAD + Vector3(-0.009 * side, 0.004, -0.191), 0.023, 0.023],
			[HEAD + Vector3(0.053 * side, -0.004, -0.207), 0.039, 0.039],
			[HEAD + Vector3(0.114 * side, -0.022, -0.193), 0.03, 0.03],
			[HEAD + Vector3(0.173 * side, -0.011, -0.169), 0.019, 0.019],
			[HEAD + Vector3(0.193 * side, 0.028, -0.157), 0.012, 0.012],
			[HEAD + Vector3(0.173 * side, 0.05, -0.156), 0.008, 0.008],
			[HEAD + Vector3(0.157 * side, 0.039, -0.16), 0.002, 0.002],
		], ["moustache%d" % side], hair, 10, 3)


func _build_hat() -> void:
	var red := Felt.material(Color("cf4843"), false)
	var gold := Felt.material(Color("f8b836"), false)
	var hat := holder("hat")
	Felt.add(hat, Felt.lathe([Vector2(0, 0.253), Vector2(0.029, 0.204), Vector2(0.117, 0),
		Vector2(0.105, -0.029), Vector2(0, -0.049)], 0, 0, 18), red)
	Felt.add(holder("hat_top"), Felt.ball(0.047), gold, Vector3(0, 0.015, 0))
	for i in 6:
		var angle := TAU * i / 6
		Felt.add(hat, Felt.ball(0.019), gold, Vector3(sin(angle) * 0.056, 0.13, cos(angle) * 0.056))
	# Pull the padded band down over his eyes for a proper nap.
	var mask := holder("mask")
	var blue := Felt.material(TEAL, false)
	Felt.add(mask, Felt.hoop(0.089, 0.12), blue, Vector3.ZERO, Vector3(1, 1.65, 1))
	for side: int in [-1, 1]:
		var at := Vector3(0.064 * side, 0, -0.092)
		Felt.add(mask, Felt.ball(0.083), blue, at, Vector3(1, 0.62, 0.42))
		var center := HEAD + MASK + at
		tube([[center + Vector3(-0.046, 0.01, -0.028), 0.003, 0.003],
			[center + Vector3(0, -0.012, -0.034), 0.008, 0.008],
			[center + Vector3(0.046, 0.01, -0.028), 0.003, 0.003]], ["mask"], Felt.material(CREAM, false), 8, 4)
