class_name Pepita
extends BirthdayGirl
## Renata's best friend: a Microceratus the size of a teapot, afraid of nothing.
## She has never once noticed that she looks delicious.

const MINT := Color("8fcfb0")
const CORAL := Color("ec6f5c")
const BEAK := Color("f2b544")
const DOTS := Color("eefaf0")


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.12, 0.01))
	bone("chest", "hips", Vector3(0, 0.185, -0.005))
	bone("head", "chest", Vector3(0, 0.255, -0.015))
	bone("jaw", "head", Vector3(0, 0.272, -0.05))
	bone("frill", "head", Vector3(0, 0.31, 0.02))
	bone("bow", "head", Vector3(0.045, 0.385, -0.005))
	var tail := chain("tail", "hips", [Vector3(0, 0.10, 0.07), Vector3(0, 0.09, 0.13)])
	var arms := {}
	var legs := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.056 * side, 0.21, -0.012), Vector3(0.078 * side, 0.16, -0.015)])
		legs[side] = chain("leg%d_" % side, "hips", [Vector3(0.042 * side, 0.10, 0.0)])
	finish_bones()
	gait = {"leg-1_1": 1.0, "leg1_1": -1.0}

	var scraps: Array[Color] = [Color("fff2d8"), CORAL, BEAK]
	var dotted := cloth(MINT, DOTS, 0.27, 38.0)
	var spine: Array[String] = ["head", "chest", "hips"]
	spine.append_array(tail)
	tube([[Vector3(0, 0.265, -0.01), 0.036, 0.036], [Vector3(0, 0.21, -0.008), 0.052, 0.050], [Vector3(0, 0.145, -0.004), 0.068, 0.068],
		[Vector3(0, 0.10, 0.02), 0.060, 0.060], [Vector3(0, 0.09, 0.08), 0.034, 0.034], [Vector3(0, 0.09, 0.14), 0.016, 0.016], [Vector3(0, 0.10, 0.18), 0.003, 0.003]],
		spine, sew(dotted, 0.36, 0.0, scraps, [[Rect2(0.33, 0.02, 0.34, 0.16), 4], [Rect2(0.05, 0.10, 0.2, 0.06), 1]]), 18, 4)
	var felt := Felt.material(MINT, false)
	var cream := Felt.material(CREAM, false)
	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		tube([[_rest[arm[0]], 0.017, 0.017], [_rest[arm[1]], 0.015, 0.015], [Vector3(0.088 * side, 0.118, -0.018), 0.016, 0.016]], arm, felt, 8, 3)
		Felt.add(holder_at_origin(arm[1]), Felt.ball(0.02), cream, Vector3(0.089 * side, 0.108, -0.019))
		Felt.button(holder_at_origin("chest"), Vector3(0.064 * side, 0.213, -0.022), Vector3(-35, 0, -55 * side), 0.017, WOOD)
		var leg := holder_at_origin("leg%d_1" % side)
		Felt.add(leg, Felt.pill(0.026, 0.09), dotted, Vector3(0.044 * side, 0.066, 0.0))
		Felt.add(leg, Felt.ball(0.034), felt, Vector3(0.046 * side, 0.018, -0.014), Vector3(0.95, 0.55, 1.3))
		_toes(leg, Vector3(0.046 * side, 0.015, -0.054), 3, 0.022, 0.0115)

	var head := holder_at_origin("head")
	Felt.add(head, Felt.ball(0.072), dotted, Vector3(0, 0.315, -0.02), Vector3(1.04, 0.92, 1))
	Felt.add(head, Felt.ball(0.05), felt, Vector3(0, 0.290, -0.068), Vector3(1.0, 0.72, 0.9))
	# A beak, always mid-order.
	Felt.add(head, Felt.ball(0.032), Felt.material(BEAK, false), Vector3(0, 0.293, -0.108), Vector3(0.95, 0.72, 1.15), Vector3(-14, 0, 0))
	Felt.add(holder_at_origin("jaw"), Felt.ball(0.028), Felt.material(BEAK.darkened(0.12), false), Vector3(0, 0.268, -0.092), Vector3(1.0, 0.42, 1.2))
	Felt.add(head, Felt.ball(0.026), Felt.material(Color("a3344a"), false), Vector3(0, 0.276, -0.082), Vector3(1.0, 0.45, 1.1))
	for side: int in [-1, 1]:
		add_eye(head, Vector3(0.036 * side, 0.350, -0.062), 0.035 if side > 0 else 0.030, Vector3(0.05, -0.16 * side, 0))
		Felt.add(head, Felt.tube(0.012, 0.002, 0.036), cream, Vector3(0.074 * side, 0.290, -0.02), Vector3.ONE, Vector3(0, 0, -112 * side))
		Felt.add(head, Felt.ball(0.013), Felt.material(Color("f29a9a"), false), Vector3(0.05 * side, 0.298, -0.082), Vector3(0.7, 0.8, 0.6))
	var frill := holder("frill")
	Felt.add(frill, Felt.lathe([Vector2(0.0, 0.010), Vector2(0.075, 0.010), Vector2(0.105, 0.004), Vector2(0.112, -0.004), Vector2(0.075, -0.008), Vector2(0.0, -0.008)], 9, 0.010),
		Felt.material(CORAL, false), Vector3(0, 0.030, 0.012), Vector3(1.0, 1, 0.92), Vector3(-72, 0, 0))
	Felt.add(frill, Felt.lathe([Vector2(0.0, 0.017), Vector2(0.066, 0.017), Vector2(0.078, 0.008)], 9, 0.007),
		Felt.patterned(Felt.Pattern.GINGHAM, scraps[0], MINT, 40.0), Vector3(0, 0.030, 0.012), Vector3(1.0, 1, 0.92), Vector3(-72, 0, 0))
	var bow := holder("bow")
	for side: int in [-1, 1]:
		Felt.add(bow, Felt.ball(0.026), Felt.material(BEAK, false), Vector3(0.023 * side, 0.0, 0), Vector3(1.0, 0.72, 0.5), Vector3(0, 0, 22 * side))
	Felt.add(bow, Felt.ball(0.011), Felt.material(CORAL, false), Vector3(0, 0, -0.008))
	flop("tail1", "tail2", 0.05, 1.6, 0.2, 0.1, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("frill", "frill", 0.09, 3.2, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()


func act(_delta: float) -> void:
	aim("chest", Vector3(0.16 + sin(clock * 2.6) * 0.03, 0, 0)) # Chest out.
	aim("head", Vector3(-0.04, sin(clock * 1.4) * 0.3, 0.06 * sin(clock * 2.0)))
	aim("jaw", Vector3(-0.30 if fmod(clock, 3.0) < 1.6 and int(clock * 6.0) % 2 else 0.0, 0, 0)) # Talking.
	for side: int in [-1, 1]:
		aim_arm(side, -0.15, 0.62, 0.5, -0.9) # Hands on hips.
	aim("tail1", Vector3(0.2, sin(clock * 5.0) * 0.25, 0))
	if cheering:
		hop(0.09)
		for side: int in [-1, 1]:
			aim_arm(side, 0.0, 2.1, 0.0)
		aim("jaw", Vector3(-0.5, 0, 0))
	elif sorry: # On someone else's behalf.
		aim("chest", Vector3(-0.05, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.5, 1.2, 1.2)
		aim("head", Vector3(0.1, 0, 0.25))


func pose(delta: float) -> void:
	super(delta)
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.6, 0, 0))
