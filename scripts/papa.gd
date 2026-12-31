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
		["plate0", "head", Vector3(0, 1.0, -0.016)], ["plate1", "head", Vector3(0, 0.96, 0.075)],
		["plate2", "chest", Vector3(0, 0.70, 0.082)], ["plate3", "chest", Vector3(0, 0.54, 0.155)],
		["brow1", "head", Vector3(0.078, 1.067, -0.156)], ["brow-1", "head", Vector3(-0.078, 1.067, -0.156)],
		["brush1", "head", Vector3(0.02, 0.857, -0.265)], ["brush-1", "head", Vector3(-0.02, 0.857, -0.265)],
	])
	var suit := Felt.material(SUIT, false)
	var white := Felt.material(Color("fbf3e2"), false)
	var orange := Felt.material(Color("e8743c"), false)
	var jacket := holder_at_origin("chest")
	Felt.add(jacket, Felt.lathe([Vector2(0.105, 0.72), Vector2(0.17, 0.645), Vector2(0.20, 0.54), Vector2(0.215, 0.40), Vector2(0.226, 0.29)], 0, 0.0, 28), suit, Vector3(0, 0, 0.025), Vector3(1, 1, 0.92))
	# Shirt front and lapels.
	Felt.add(jacket, Felt.ball(0.10), white, Vector3(0, 0.60, -0.092), Vector3(0.75, 1.25, 0.72))
	for side: int in [-1, 1]:
		Felt.add(jacket, Felt.leaf(0.045, 0.24, 0.016), Felt.material(SUIT.lightened(0.18), false), Vector3(0.012 * side, 0.46, -0.182),
			Vector3.ONE).basis = Basis(Vector3.BACK, -0.38 * side) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI / 2)
		# A bow tie as wide as his face.
		Felt.add(jacket, Felt.lathe([Vector2(0.012, 0.0), Vector2(0.035, -0.04), Vector2(0.059, -0.105), Vector2(0.03, -0.11)], 0, 0.0, 12),
			Felt.patterned(Felt.Pattern.DOTS, Color("f3b63f"), CREAM, 24.0), Vector3(0, 0.72, -0.134), Vector3(1, 1, 0.6), Vector3(0, 0, 90 * side))
		# Sleeves.
		var sleeve := holder("arm%d_1" % side)
		Felt.add(sleeve, Felt.ball(0.055), suit, Vector3(0, -0.007, 0.012))
		Felt.add(sleeve, Felt.lathe([Vector2(0.041, 0.032), Vector2(0.051, 0.0), Vector2(0.068, -0.057), Vector2(0.066, -0.15)], 0, 0.0, 14), suit, Vector3(0, -0.012, 0.004), Vector3.ONE, Vector3(0, 0, 10 * side))
		var cuff := holder("arm%d_2" % side)
		Felt.add(cuff, Felt.lathe([Vector2(0.060, 0.03), Vector2(0.062, -0.08), Vector2(0.066, -0.10)], 0, 0.0, 14), suit)
		Felt.add(cuff, Felt.ball(0.064), suit)
		Felt.add(cuff, Felt.tube(0.066, 0.061, 0.04), white, Vector3(0, -0.114, 0))
		# Trousers and polished shoes.
		var leg := holder("foot%d" % side)
		Felt.add(leg, Felt.lathe([Vector2(0.095, 0.16), Vector2(0.10, 0.06), Vector2(0.09, -0.067)], 0, 0.0, 16), suit)
		Felt.add(leg, Felt.ball(0.088), Felt.shiny(Color("3a2430"), 0.3), Vector3(0, -0.066, -0.06), Vector3(1.05, 0.62, 1.61))
	Felt.add(holder_at_origin("hips"), Felt.lathe([Vector2(0.204, 0.43), Vector2(0.216, 0.30), Vector2(0.188, 0.19), Vector2(0.10, 0.12)], 0, 0.0, 28), suit, Vector3(0, 0, 0.02), Vector3(1, 1, 0.92))
	Felt.button(jacket, Vector3(0, 0.45, -0.172), Vector3(-85, 0, 0), 0.028, Color("f3b63f"))
	Felt.button(jacket, Vector3(0, 0.38, -0.182), Vector3(-88, 0, 0), 0.028, Color("f3b63f"))
	Felt.add(jacket, Felt.ball(0.036), Felt.material(Color("e2557c"), false), Vector3(-0.115, 0.625, -0.125))

	build_face(GREEN, CREAM, 0.083)
	var hair := Felt.material(Color("3d2330"), false)
	for side: int in [-1, 1]:
		var eye := eyes[0 if side < 0 else 1]
		eye.position = Vector3(0.083 * side, 0.098, -0.12)
		eye.add_lid(Felt.material(GREEN, false), 0.0, -0.10 * side)
		Felt.add(holder("brow%d" % side), Felt.pill(0.016, 0.10), hair, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, 90))
		# A broad, upturned brush on each side of his snout.
		tube([
			[Vector3(0, 0.858, -0.272), 0.019, 0.019], [Vector3(0.055 * side, 0.85, -0.266), 0.034, 0.037],
			[Vector3(0.109 * side, 0.85, -0.235), 0.029, 0.031], [Vector3(0.154 * side, 0.884, -0.19), 0.016, 0.016],
			[Vector3(0.155 * side, 0.90, -0.18), 0.003, 0.003],
		], ["brush%d" % side], hair, 10, 3)
	for i in 4:
		var tall: float = [0.165, 0.14, 0.16, 0.13][i]
		var plate := Node3D.new()
		plate.rotation.x = [0.1, 0.8, 1.0, 1.2][i]
		plate.rotation.y = 0.84 if i == 0 else 0.0
		holder("plate%d" % i).add_child(plate)
		Felt.add(plate, Felt.leaf(tall * 0.42, tall, 0.023), orange)
		Felt.add(plate, Felt.leaf(tall * 0.30, tall * 0.74, 0.034), Felt.material(Color("f0a03c"), false), Vector3(0, 0.008, 0))
		flop("plate%d" % i, "plate%d" % i, tall, 1.6, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	# The shoebox, lid askew, all four heels in the air.
	var box := holder("box")
	var card := Felt.patterned(Felt.Pattern.DOTS, Color("f7d9c4"), ROSE, 15.0)
	Felt.add(box, Felt.box(Vector3(0.27, 0.13, 0.16)), card)
	Felt.add(box, Felt.box(Vector3(0.29, 0.035, 0.18)), Felt.material(ROSE, false), Vector3(0.02, 0.075, 0.02), Vector3.ONE, Vector3(-10, 6, 5))
	for i in 4:
		_add_shoe(box, Vector3(-0.09 + i * 0.06, 0.13, -0.045 + 0.02 * (i % 2)), Vector3(180 + 12 * (i % 2), 90 + 20 * i, 14 * (i - 1.5)), 0.8)
	_add_shoe(holder("shoe"), Vector3(0, -0.015, -0.02), Vector3(0, 90, 0), 1.28)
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
	Felt.add(shoe, Felt.pill(0.026, 0.13), satin, Vector3(0, 0.04, 0.0), Vector3(1, 1, 0.66), Vector3(60, 0, 0))
	Felt.add(shoe, Felt.tube(0.008, 0.023, 0.066), Felt.shiny(Color("f3b63f")), Vector3(0, 0.028, 0.048))


func act(delta: float) -> void:
	var way := toward_cause()
	var beat := sin(clock * 6.0)
	var lids := 0.0
	var rise := 0.0
	var worry := 0.19
	aim("hips", Vector3.ZERO)
	aim_arm(-1, 0.95, -0.35, 0.95, 0.55)
	match mood:
		Mood.WAITING: # Polishes a shoe on the lid.
			aim_arm(1, 0.89 + sin(clock * 9.0) * 0.11, -0.15, 0.91, 0.35)
			aim("chest", Vector3(-0.12, 0, 0))
			aim("neck", Vector3(-0.05, 0, sin(clock * 1.5) * 0.13))
			aim("head", Vector3(0.24, 0, 0))
		Mood.MET: # Shoe aloft, chest out and one foot tapping.
			rise = 0.018 * (1.0 + beat)
			aim("chest", Vector3(0.135 + 0.055 * beat, 0, 0.058))
			aim("neck", Vector3(0.18, -0.17, -0.2))
			aim_arm(1, -0.10, 1.76, -0.04, -1.08 + beat * 0.10)
			aim("shoe", Vector3(0.08, 0.02, -2.82))
			aim("foot1", Vector3(absf(beat) * 0.5, 0, 0))
			worry = -0.06
		Mood.UNMET: # Hugs the box and cranes around the obstruction.
			rise = -0.058
			var side := -1.0 if way.x < 0 else 1.0
			var scan := sin(clock * 3.4)
			aim("chest", Vector3(-0.18, -0.24 * side, -0.42 * side))
			aim("neck", Vector3(0.15, scan * 0.31, -0.42 * side))
			aim("head", Vector3(0.38, -0.31 * way.x, 0.43 * side))
			aim_arm(1, 1.0, -0.35, 1.0, 0.6)
			aim_arm(-1, 1.0, -0.35, 1.0, 0.6)
			worry = 0.46
		Mood.LIMP:
			rise = -0.124
			aim("chest", Vector3(-0.75, 0, 0.24))
			aim("neck", Vector3(-0.92, 0, 0.36))
			aim("head", Vector3(0.32, 0, 0.32))
			for side: int in [-1, 1]:
				aim_arm(side, 0.88, 0.28, 0.0)
			lids = 0.96

	# Keep the feet planted through the bounce and slump.
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))
	for eye in eyes:
		eye.droop = lids
	for side: int in [-1, 1]:
		aim("brow%d" % side, Vector3(0, 0, -side * worry))

	# A spin in place moves the two shoulders in opposite directions.
	var facing := global_basis.orthonormalized()
	var yaw := (_last_basis.inverse() * facing).get_euler().y if clock > delta else 0.0
	_last_basis = facing
	var lag := clampf(yaw * 0.05 / maxf(delta, 0.001), -0.8, 0.8)
	for side: int in [-1, 1]:
		var arm := "arm%d_1" % side
		aim(arm, _aims[arm] + Vector3(-lag * side, -lag, 0))
