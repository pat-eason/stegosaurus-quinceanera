class_name Renata
extends BirthdayGirl
## A T. rex who cries at weddings, birthdays and nice weather. Enormous head,
## enormous heart, arms that can't reach her own tears.

const RASPBERRY := Color("b92a55")
const ROSE := Color("e58a93")
const DOTS := Color("f6d3cc")
const TEAR := Color("4d9df0")

## Ribbon tears down both cheeks.
var crying := false
## The bottom lip, from a full frown at -1 to a brave, wobbly smile at 1.
var smile := -0.8


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.42, 0.05))
	bone("chest", "hips", Vector3(0, 0.62, 0.02))
	bone("neck", "chest", Vector3(0, 0.80, 0.01))
	bone("head", "neck", Vector3(0, 0.92, -0.02))
	bone("jaw", "head", Vector3(0, 0.945, -0.10))
	for i in 5: # Around the bottom lip, from her right to her left.
		var angle := (i - 2) * 0.62
		bone("lip%d" % i, "jaw", Vector3(sin(angle) * 0.175, 0.893, -0.115 - cos(angle) * 0.165))
	var tail := chain("tail", "hips", [Vector3(0, 0.31, 0.23), Vector3(0, 0.21, 0.37), Vector3(0, 0.13, 0.50)])
	var arms := {}
	var legs := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.165 * side, 0.73, -0.07), Vector3(0.205 * side, 0.645, -0.105)])
		legs[side] = chain("leg%d_" % side, "hips", [Vector3(0.165 * side, 0.41, 0.02), Vector3(0.185 * side, 0.22, -0.03)])
		bone("brow%d" % side, "head", Vector3(0.095 * side, 1.265, -0.225))
		chain("tear%d_" % side, "head", [Vector3(0.105 * side, 1.115, -0.292), Vector3(0.132 * side, 1.02, -0.315), Vector3(0.152 * side, 0.92, -0.30)])
	finish_bones()
	gait = {"leg-1_1": 0.8, "leg1_1": -0.8}

	var scraps: Array[Color] = [Color("f6e8cf"), Color("dd4f78"), Color("efa83c")]
	var dotted := cloth(RASPBERRY, DOTS, 0.27, 16.0)
	var plain := cloth(RASPBERRY, DOTS, 0.0)
	var body := sew(dotted, 1.1, 7.0, scraps, [[Rect2(0.355, 0.20, 0.29, 0.36), 2], [Rect2(0.68, 0.28, 0.15, 0.17), 1], [Rect2(0.03, 0.10, 0.18, 0.16), 2],
		[Rect2(0.83, 0.62, 0.15, 0.15), 1], [Rect2(0.42, 0.03, 0.16, 0.10), 1]])
	var spine: Array[String] = ["head", "neck", "chest", "hips"]
	spine.append_array(tail)
	tube([[Vector3(0, 0.92, 0.0), 0.11, 0.11], [Vector3(0, 0.81, 0.01), 0.135, 0.13], [Vector3(0, 0.70, 0.02), 0.178, 0.17],
		[Vector3(0, 0.56, 0.01), 0.225, 0.225], [Vector3(0, 0.43, 0.03), 0.235, 0.235], [Vector3(0, 0.33, 0.15), 0.185, 0.18],
		[Vector3(0, 0.25, 0.28), 0.125, 0.125], [Vector3(0, 0.17, 0.41), 0.082, 0.082], [Vector3(0, 0.10, 0.53), 0.045, 0.045], [Vector3(0, 0.07, 0.63), 0.008, 0.008]],
		spine, body, 26, 4)

	var sleeve := sew(dotted, 0.2, 9.0, scraps, [])
	var trouser := sew(dotted, 0.72, 9.0, scraps, [[Rect2(0.36, 0.13, 0.30, 0.13), 1], [Rect2(0.70, 0.27, 0.2, 0.10), 1]])
	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		tube([[Vector3(0.145 * side, 0.755, -0.05), 0.030, 0.030], [Vector3(0.172 * side, 0.715, -0.075), 0.041, 0.041], [Vector3(0.205 * side, 0.645, -0.105), 0.031, 0.031],
			[Vector3(0.212 * side, 0.575, -0.125), 0.031, 0.031]], arm, sleeve, 10, 3)
		var hand := holder_at_origin(arm[1])
		for finger in 2:
			Felt.add(hand, Felt.pill(0.019, 0.062), Felt.material(BONE_WHITE, false), Vector3(0.212 * side + (finger - 0.5) * 0.031, 0.545, -0.133), Vector3.ONE, Vector3(16, 0, (finger - 0.5) * 22))
		Felt.button(holder_at_origin("chest"), Vector3(0.196 * side, 0.748, -0.085), Vector3(-28, 0, -62 * side), 0.036, WOOD)
		var leg: Array[String] = legs[side]
		tube([[Vector3(0.12 * side, 0.50, 0.04), 0.08, 0.09], [Vector3(0.162 * side, 0.41, 0.02), 0.132, 0.15], [Vector3(0.18 * side, 0.28, -0.02), 0.115, 0.125],
			[Vector3(0.185 * side, 0.18, -0.03), 0.095, 0.10], [Vector3(0.185 * side, 0.06, -0.03), 0.105, 0.115]], leg, trouser, 16, 4)
		Felt.button(holder_at_origin(leg[0]), Vector3(0.293 * side, 0.40, 0.01), Vector3(0, 0, -84 * side), 0.048, WOOD)
		Felt.button(holder_at_origin(leg[1]), Vector3(0.245 * side, 0.215, -0.092), Vector3(-50, 0, -50 * side), 0.036, WOOD)
		var foot := holder_at_origin(leg[1])
		Felt.add(foot, Felt.ball(0.125), dotted, Vector3(0.187 * side, 0.052, -0.055), Vector3(0.92, 0.44, 1.18))
		_toes(foot, Vector3(0.187 * side, 0.036, -0.185), 4, 0.088, 0.036)
		flop(arm[0], arm[1], 0.08, 2.6, 0.25, 0.08, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)

	_build_head(dotted, plain, scraps)
	flop("tail1", "tail3", 0.14, 1.7, 0.25, 0.2, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("tear-1_2", "tear-1_3", 0.08, 1.2, 0.2, 0.2, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("tear1_2", "tear1_3", 0.08, 1.2, 0.2, 0.2, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	merge_parts()


func _build_head(dotted: ShaderMaterial, plain: ShaderMaterial, scraps: Array[Color]) -> void:
	var head := holder_at_origin("head")
	var jaw := holder_at_origin("jaw")
	# A skull like a beanbag, flat enough on top for a small friend to stand on.
	var skull := Felt.ball(0.23)
	skull.radial_segments = 30
	skull.rings = 16
	Felt.add(head, skull, sew(dotted, 1.4, 0.0, scraps, [[Rect2(0.66, 0.50, 0.14, 0.24), 1], [Rect2(0.10, 0.26, 0.16, 0.22), 1], [Rect2(0.21, 0.52, 0.12, 0.20), 4]], 0.7), Vector3(0, 1.13, 0.0), Vector3(1.0, 0.98, 0.98))
	Felt.add(head, Felt.ball(0.2), plain, Vector3(0, 1.17, -0.075), Vector3(0.96, 0.82, 0.86))
	# Muzzle, in one plain wide piece with a gingham bridge.
	Felt.add(head, Felt.ball(0.2), plain, Vector3(0, 1.03, -0.16), Vector3(1.02, 0.50, 0.86))
	Felt.add(head, Felt.ball(0.1), Felt.patterned(Felt.Pattern.GINGHAM, scraps[0], scraps[1], 26.0), Vector3(0, 1.092, -0.235), Vector3(0.66, 0.42, 0.74), Vector3(18, 0, 0))
	Felt.add(head, Felt.ball(0.17), Felt.material(Color("4d1026"), false), Vector3(0, 0.955, -0.13), Vector3(1.04, 0.30, 0.98))
	var dark := Felt.material(Color("551029"), false)
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.0185), dark, Vector3(0.05 * side, 1.063, -0.326), Vector3(1, 1, 0.7))
		# Two blunt teeth. She's never used them on anybody.
		Felt.add(head, Felt.pill(0.027, 0.085), Felt.material(BONE_WHITE, false), Vector3(0.088 * side, 0.945, -0.275), Vector3(1, 1, 0.8), Vector3(-6, 0, -3 * side))
		Felt.button(head, Vector3(0.228 * side, 1.02, -0.02), Vector3(0, 0, -90 * side), 0.045, WOOD)
		add_eye(head, Vector3(0.093 * side, 1.182, -0.225), 0.080 if side < 0 else 0.058, Vector3(0.05, -0.14 * side, 0))
		# Eyebrows that have heard some news.
		# Thick by her nose, thin and drooping at the far end.
		tube([[Vector3(0.040 * side, 1.302, -0.252), 0.006, 0.006], [Vector3(0.056 * side, 1.292, -0.254), 0.017, 0.013], [Vector3(0.095 * side, 1.272, -0.240), 0.015, 0.012],
			[Vector3(0.140 * side, 1.238, -0.205), 0.010, 0.009], [Vector3(0.158 * side, 1.220, -0.185), 0.003, 0.003]], ["brow%d" % side], Felt.material(Color("2a1a22"), false), 8, 3)
		var tears: Array[String] = ["tear%d_1" % side, "tear%d_2" % side, "tear%d_3" % side]
		tube([[Vector3(0.10 * side, 1.135, -0.285), 0.012, 0.006], [_rest[tears[0]], 0.026, 0.007], [_rest[tears[1]], 0.031, 0.007],
			[_rest[tears[2]], 0.035, 0.008], [_rest[tears[2]] + Vector3(0.008 * side, -0.075, 0.02), 0.043, 0.012], [_rest[tears[2]] + Vector3(0.010 * side, -0.11, 0.025), 0.012, 0.005]], tears, Felt.material(TEAR, false), 10, 3)
	# Stitches over the middle of her head.
	var seam: Array[Transform3D] = []
	for i in 13:
		var angle := 0.75 - i * 0.17
		seam.append(Transform3D(Basis(Vector3.RIGHT, -angle), Vector3(0, 1.13 + cos(angle) * 0.228, -sin(angle) * 0.228)))
	Felt.stitches(head, seam, Vector3(0.042, 0.010, 0.010))
	var pink := Felt.material(ROSE, false)
	Felt.add(jaw, Felt.ball(0.16), pink, Vector3(0, 0.888, -0.115), Vector3(1.04, 0.32, 1.0))
	Felt.add(jaw, Felt.ball(0.08), Felt.material(Color("ee6f86"), false), Vector3(0, 0.927, -0.15), Vector3(1.1, 0.3, 1.2))
	var rim := []
	var names: Array[String] = []
	for i in 5:
		names.append("lip%d" % i)
		var fat := 0.040 + 0.012 * (i % 2)
		rim.append([_rest[names[i]], fat, fat * 0.92])
	rim.push_front([Vector3(-0.185, 0.905, -0.10), 0.016, 0.016])
	rim.push_back([Vector3(0.185, 0.905, -0.10), 0.016, 0.016])
	tube(rim, names, pink, 12, 4)


func act(_delta: float) -> void:
	# A sniffle every few seconds: up fast, down in two sobs.
	var sniff := fmod(clock, 3.4)
	var sob := (sin(sniff * 16.0) * exp(-sniff * 2.2)) * (1.0 if crying or sorry else 0.35)
	aim("hips", Vector3(0, 0, sin(clock * 1.3) * 0.04))
	aim("chest", Vector3(0.10 * sob, 0, 0))
	aim("neck", Vector3(-0.08 + 0.16 * sob, 0, sin(clock * 1.1) * 0.06))
	aim("head", Vector3(-0.05 + 0.10 * sob, sin(clock * 0.8) * 0.12, 0.05 * sin(clock * 0.9)))
	aim("jaw", Vector3(-0.08 - 0.10 * absf(sob), 0, 0))
	for i in 3:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.6 - i * 0.6) * 0.12, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.35 + 0.2 * sob, 0.12, 0.5, 0.1)
	if cheering: # Happiest tears in the room.
		hop(0.13)
		aim("head", Vector3(0.14, 0, 0.12 * (1.0 if _hop % 12 < 6 else -1.0)))
		aim("jaw", Vector3(-0.32, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.6 + sin(clock * 24.0 + side) * 0.35, 1.7, 0.3)
	elif sorry: # Face down on the floor, as usual.
		aim("hips", Vector3(-0.42, 0, 0))
		aim("chest", Vector3(-0.38, 0, 0))
		aim("neck", Vector3(-0.35, 0, 0.06 * sin(clock * 9.0)))
		aim("head", Vector3(0.45, 0, 0))
		aim("jaw", Vector3(-0.25, 0, 0))
		for side: int in [-1, 1]: # The legs stay under her.
			aim("leg%d_1" % side, Vector3(0.42, 0, 0))
			aim_arm(side, 1.1, 0.3, 0.7)
		aim("tail1", Vector3(0.5, 0, 0))


func pose(delta: float) -> void:
	super(delta)
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.5, 0, 0))
	var want := smile
	if cheering:
		want = 0.9
	elif sorry:
		want = -1.0
	for i in 5: # The corners lead and the middle does the opposite, wobbling.
		var out := absf(i - 2) / 2.0
		var curve: float = lerpf(-0.034, 0.050, out) * want
		var wobble := sin(clock * 31.0 + i * 2.1) * 0.0045
		shift("lip%d" % i, Vector3(0.010 * (i - 2) * maxf(want, 0.0), curve + wobble, 0))
	for side: int in [-1, 1]:
		turn("brow%d" % side, Vector3(0, 0, -side * (0.12 + 0.14 * sin(clock * 1.7) * 0.3)))
		shift("brow%d" % side, Vector3(0, 0.014 * maxf(want, 0.0) + 0.004 * sin(clock * 2.1), 0))
		var weep := 1.0 if crying or cheering or sorry else 0.0001
		skeleton.set_bone_pose_scale(skeleton.find_bone("tear%d_1" % side), Vector3.ONE * weep)


## Where Pepita stands, in Renata's own space.
func perch() -> Vector3:
	return Vector3(0, 1.345, 0.0)
