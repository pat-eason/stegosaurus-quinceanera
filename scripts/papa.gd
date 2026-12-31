class_name Papa
extends Relative
## Estela's father: her green and orange, a tight tuxedo, and a shoebox with
## four heels sticking out that he must get to her.

const GREEN := Color("7fa05c")
const SUIT := Color("4b3558")
const ROSE := Color("ee6d8d")


func _ready() -> void:
	build(GREEN, CREAM, [
		["box", "chest", Vector3(0, 0.50, -0.27)], ["shoe", "arm1_3", Vector3(0.21, 0.27, -0.03)],
		["plate0", "head", Vector3(0, 1.02, 0.02)], ["plate1", "head", Vector3(0, 0.96, 0.11)],
		["plate2", "chest", Vector3(0, 0.70, 0.12)], ["plate3", "chest", Vector3(0, 0.54, 0.17)],
		["brush1", "head", Vector3(0.02, 0.85, -0.24)], ["brush-1", "head", Vector3(-0.02, 0.85, -0.24)],
	])
	var suit := Felt.material(SUIT, false)
	var white := Felt.material(Color("fbf3e2"), false)
	var orange := Felt.material(Color("e8743c"), false)
	var jacket := holder_at_origin("chest")
	Felt.add(jacket, Felt.lathe([Vector2(0.105, 0.72), Vector2(0.17, 0.645), Vector2(0.20, 0.54), Vector2(0.215, 0.40), Vector2(0.225, 0.33)], 0, 0.0, 28), suit, Vector3(0, 0, 0.025), Vector3(1, 1, 0.92))
	# Shirt front and lapels.
	Felt.add(jacket, Felt.ball(0.10), white, Vector3(0, 0.60, -0.092), Vector3(0.75, 1.25, 0.72))
	for side: int in [-1, 1]:
		Felt.add(jacket, Felt.leaf(0.045, 0.24, 0.016), Felt.material(SUIT.lightened(0.18), false), Vector3(0.012 * side, 0.46, -0.182),
			Vector3.ONE).basis = Basis(Vector3.BACK, -0.38 * side) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI / 2)
		# A bow tie as wide as his face.
		Felt.add(jacket, Felt.lathe([Vector2(0.012, 0.0), Vector2(0.035, -0.04), Vector2(0.055, -0.09), Vector2(0.03, -0.10)], 0, 0.0, 12),
			Felt.patterned(Felt.Pattern.DOTS, Color("f3b63f"), CREAM, 24.0), Vector3(0, 0.725, -0.125), Vector3(1, 1, 0.6), Vector3(0, 0, 90 * side))
		# Sleeves.
		var sleeve := holder("arm%d_1" % side)
		Felt.add(sleeve, Felt.lathe([Vector2(0.045, 0.045), Vector2(0.066, 0.0), Vector2(0.062, -0.13)], 0, 0.0, 14), suit, Vector3(0.01 * side, 0, 0), Vector3.ONE, Vector3(0, 0, 10 * side))
		Felt.add(holder("arm%d_2" % side), Felt.lathe([Vector2(0.060, 0.03), Vector2(0.062, -0.08), Vector2(0.066, -0.10)], 0, 0.0, 14), suit)
		# Trousers and polished shoes.
		var leg := holder("foot%d" % side)
		Felt.add(leg, Felt.lathe([Vector2(0.095, 0.16), Vector2(0.10, 0.06), Vector2(0.09, -0.04)], 0, 0.0, 16), suit)
		Felt.add(leg, Felt.ball(0.088), Felt.shiny(Color("3a2430"), 0.3), Vector3(0, -0.075, -0.06), Vector3(0.98, 0.58, 1.5))
	Felt.add(holder_at_origin("hips"), Felt.lathe([Vector2(0.20, 0.42), Vector2(0.212, 0.30), Vector2(0.185, 0.19), Vector2(0.10, 0.12)], 0, 0.0, 28), suit, Vector3(0, 0, 0.02), Vector3(1, 1, 0.92))
	Felt.button(jacket, Vector3(0, 0.45, -0.172), Vector3(-85, 0, 0), 0.028, Color("f3b63f"))
	Felt.button(jacket, Vector3(0, 0.38, -0.182), Vector3(-88, 0, 0), 0.028, Color("f3b63f"))
	Felt.add(jacket, Felt.ball(0.036), Felt.material(Color("e2557c"), false), Vector3(-0.115, 0.625, -0.125))

	var head := build_face(GREEN, CREAM, 0.076)
	var hair := Felt.material(Color("3d2330"), false)
	for side: int in [-1, 1]:
		Felt.add(head, Felt.pill(0.016, 0.10), hair, Vector3(0.078 * side, 0.195, -0.12), Vector3.ONE, Vector3(0, 0, 90 - 16 * side))
		var brush := holder("brush%d" % side)
		for lock: Array in [[0.03, 0.0, 0.034, 1.35], [0.085, -0.008, 0.028, 1.45], [0.13, 0.014, 0.017, 2.3]]:
			Felt.add(brush, Felt.pill(lock[2], lock[2] * 3.4), hair, Vector3((lock[0] - 0.015) * side, lock[1], -0.01), Vector3.ONE, Vector3(0, 0, rad_to_deg(lock[3]) * side))
	for i in 4:
		var tall: float = [0.17, 0.13, 0.16, 0.13][i]
		var plate := Node3D.new()
		plate.rotation.x = [0.1, 0.8, 1.0, 1.2][i]
		holder("plate%d" % i).add_child(plate)
		Felt.add(plate, Felt.leaf(tall * 0.42, tall, 0.016), orange)
		Felt.add(plate, Felt.leaf(tall * 0.30, tall * 0.74, 0.027), Felt.material(Color("f0a03c"), false), Vector3(0, 0.008, 0))
		flop("plate%d" % i, "plate%d" % i, tall, 1.6, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	# The shoebox, lid askew, all four heels in the air.
	var box := holder("box")
	var card := Felt.patterned(Felt.Pattern.DOTS, Color("f7d9c4"), ROSE, 15.0)
	Felt.add(box, Felt.box(Vector3(0.27, 0.13, 0.16)), card)
	Felt.add(box, Felt.box(Vector3(0.29, 0.035, 0.18)), Felt.material(ROSE, false), Vector3(0.02, 0.075, 0.02), Vector3.ONE, Vector3(-10, 6, 5))
	for i in 4:
		_add_shoe(box, Vector3(-0.09 + i * 0.06, 0.13, -0.045 + 0.02 * (i % 2)), Vector3(180 + 12 * (i % 2), 90 + 20 * i, 14 * (i - 1.5)), 0.8)
	_add_shoe(holder("shoe"), Vector3(0, -0.03, -0.02), Vector3(0, 90, 0), 1.0)
	merge_parts()
	for side: int in [-1, 1]:
		flop("brush%d" % side, "brush%d" % side, 0.13, 1.6, 0.2, 0.1)
	flop("box", "box", 0.15, 3.0, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)


## A high-heeled quinceañera shoe, toe toward -Z.
func _add_shoe(parent: Node3D, at: Vector3, turned: Vector3, size: float) -> void:
	var shoe := Node3D.new()
	shoe.position = at
	shoe.rotation_degrees = turned
	shoe.scale = Vector3.ONE * size
	parent.add_child(shoe)
	var satin := Felt.shiny(ROSE, 0.45)
	Felt.add(shoe, Felt.ball(0.04), satin, Vector3(0, 0.012, -0.055), Vector3(0.8, 0.45, 1.3))
	Felt.add(shoe, Felt.pill(0.026, 0.13), satin, Vector3(0, 0.04, 0.0), Vector3(1, 1, 0.7), Vector3(-62, 0, 0))
	Felt.add(shoe, Felt.tube(0.007, 0.020, 0.085), Felt.shiny(Color("f3b63f")), Vector3(0, 0.022, 0.055))


func act(_delta: float) -> void:
	var way := toward_cause()
	aim_arm(-1, 0.95, -0.35, 0.95, 0.55) # One arm always keeps the box.
	aim("shoe", Vector3.ZERO)
	match mood:
		Mood.WAITING: # Polishes a shoe on the lid.
			aim_arm(1, 0.95 + sin(clock * 9.0) * 0.12, -0.15, 1.0, 0.35)
			aim("neck", Vector3(-0.35, 0, sin(clock * 1.5) * 0.08))
		Mood.MET: # Chest out, box offered, one foot tapping.
			aim("chest", Vector3(0.16, 0, 0))
			aim_arm(1, 1.45, 0.75, 0.55)
			aim("foot1", Vector3(absf(sin(clock * 6.0)) * 0.5, 0, 0))
		Mood.UNMET: # Left, right, left: no way through.
			var scan := signf(sin(clock * 3.4))
			aim("hips", Vector3(-0.10, scan * 0.55, 0))
			aim("chest", Vector3(-0.32, 0, 0) + lean(way, 0.08))
			aim("neck", Vector3(-0.22, scan * 0.55, 0))
			aim_arm(1, 1.0, -0.35, 1.0, 0.6)
			aim_arm(-1, 1.0, -0.35, 1.0, 0.6)
		Mood.LIMP:
			aim_arm(1, 0.5, 0.05, 0.0)
			aim_arm(-1, 0.5, 0.05, 0.0)
