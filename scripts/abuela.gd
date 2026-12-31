class_name Abuela
extends Puppet
## A stegosaurus grandmother: droopy neck, lace shawl, big glasses, tiny plates.

const LILAC := Color("a886cc")
const CREAM := Color("f3e3c4")


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.22, 0.02))
	bone("chest", "hips", Vector3(0, 0.42, 0.03))
	var neck := chain("neck", "chest", [Vector3(0, 0.58, 0.02), Vector3(0, 0.70, -0.03)])
	bone("head", "neck2", Vector3(0, 0.79, -0.11))
	var tail := chain("tail", "hips", [Vector3(0, 0.16, 0.22), Vector3(0, 0.11, 0.34), Vector3(0, 0.08, 0.45)])
	var arms := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest",
			[Vector3(0.18 * side, 0.50, -0.03), Vector3(0.27 * side, 0.40, -0.07), Vector3(0.30 * side, 0.28, -0.11)])
	for i in 4:
		bone("plate%d" % i, ["neck1", "chest", "chest", "hips"][i],
			[Vector3(0, 0.66, 0.12), Vector3(0, 0.55, 0.19), Vector3(0, 0.42, 0.25), Vector3(0, 0.28, 0.27)][i])
	bone("bun", "head", Vector3(0, 0.95, 0.0))
	bone("bag", "arm1_3", Vector3(0.30, 0.25, -0.12))
	finish_bones()

	var felt := Felt.material(LILAC)
	var smooth := Felt.material(LILAC, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(LILAC, CREAM, Vector2(0.05, 0.13), Felt.Pattern.GINGHAM, CREAM, Color("d9739a"))
	tube([
		[Vector3(0, 0.79, -0.10), 0.08, 0.08], [Vector3(0, 0.66, -0.01), 0.088, 0.088],
		[Vector3(0, 0.54, 0.03), 0.13, 0.13], [Vector3(0, 0.40, 0.03), 0.20, 0.19],
		[Vector3(0, 0.22, 0.02), 0.22, 0.22], [Vector3(0, 0.10, 0.02), 0.16, 0.16],
	], ["head", neck[1], neck[0], "chest", "hips"], body, 24)
	tube([[Vector3(0, 0.18, 0.12), 0.12, 0.12], [Vector3(0, 0.13, 0.28), 0.075, 0.075],
		[Vector3(0, 0.09, 0.42), 0.04, 0.04], [Vector3(0, 0.08, 0.52), 0.008, 0.008]], tail, smooth, 14)

	# Sunday dress, with a ruffled hem.
	var skirt := holder_at_origin("hips")
	var floral := Felt.patterned(Felt.Pattern.FLORAL, Color("fff0d6"), Color("e0578a"), 11.0)
	Felt.add(skirt, Felt.lathe([Vector2(0.205, 0.40), Vector2(0.25, 0.28), Vector2(0.30, 0.16), Vector2(0.34, 0.07)], 9, 0.025), floral)
	Felt.add(skirt, Felt.lathe([Vector2(0.325, 0.10), Vector2(0.36, 0.06), Vector2(0.385, 0.015)], 16, 0.02),
		Felt.material(Color("e0578a"), false))
	Felt.stitch_ring(skirt, Vector3(0, 0.115, 0), 0.337, 30, Vector3(0.036, 0.012, 0.012))
	for side: int in [-1, 1]: # Slippers.
		Felt.add(skirt, Felt.ball(0.085), Felt.material(Color("4fa7a3")), Vector3(0.12 * side, 0.045, -0.33), Vector3(1, 0.6, 1.4))
		Felt.add(skirt, Felt.ball(0.035), cream, Vector3(0.12 * side, 0.09, -0.40))

	# Lace shawl, pinned with a button.
	var shawl := holder_at_origin("chest")
	var red := Felt.material(Color("c93c55"), false)
	var wrap: Array[Vector2] = [Vector2(0.125, 0.585), Vector2(0.18, 0.52), Vector2(0.235, 0.44), Vector2(0.275, 0.36)]
	Felt.add(shawl, Felt.lathe(wrap, 11, 0.018), red, Vector3(0, 0, 0.02))
	Felt.stitch_ring(shawl, Vector3(0, 0.455, 0.02), 0.236, 26, Vector3(0.035, 0.012, 0.012))
	var fringe: Array[Transform3D] = []
	for i in 34:
		var angle := TAU * i / 34
		fringe.append(Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.BACK, PI / 2 + 0.1 * sin(i * 2.7)),
			Vector3(sin(angle) * 0.283, 0.325, 0.02 + cos(angle) * 0.283)))
	Felt.stitches(shawl, fringe, Vector3(0.085, 0.014, 0.014), Color("ffd98a"))
	Felt.button(shawl, Vector3(0, 0.50, -0.185), Vector3(-65, 0, 0), 0.042, Color("f3b63f"))

	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		noodle(arm, Vector3(0.31 * side, 0.20, -0.15), 0.05, smooth)
		var hand := holder(arm[2])
		Felt.add(hand, Felt.ball(0.058), smooth, Vector3(0.012 * side, -0.09, -0.04), Vector3(1, 0.8, 1.1))
		for finger in 3:
			Felt.add(hand, Felt.ball(0.024), cream, Vector3(0.012 * side + (finger - 1) * 0.034, -0.105, -0.09))
		Felt.button(shawl, Vector3(0.225 * side, 0.475, -0.05), Vector3(0, 0, -62 * side), 0.045, Color("c98a4b"))
		flop(arm[0], arm[2], 0.1, 0.5, 0.25, 0.6)

	_build_head(felt, smooth, cream)

	var plate := Felt.patterned(Felt.Pattern.DOTS, Color("e58bb0"), Color("fff0d6"), 26.0)
	var rim := Felt.material(Color("7d58ad"), false)
	for i in 4:
		var tall: float = [0.12, 0.17, 0.17, 0.13][i]
		var plate_holder := Node3D.new()
		plate_holder.rotation.x = 0.55 + i * 0.12
		holder("plate%d" % i).add_child(plate_holder)
		Felt.add(plate_holder, Felt.leaf(tall * 0.42, tall * 1.1, 0.02), rim)
		Felt.add(plate_holder, Felt.leaf(tall * 0.31, tall * 0.85, 0.032), plate, Vector3(0, 0.01, 0))
		flop("plate%d" % i, "plate%d" % i, tall, 1.2, 0.2, 0.1, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	# Handbag on a loose strap.
	var bag := holder("bag")
	var leather := Felt.material(Color("4fa7a3"), false)
	Felt.add(bag, Felt.lathe([Vector2(0, 0.0), Vector2(0.06, -0.005), Vector2(0.085, -0.07), Vector2(0.06, -0.12), Vector2(0, -0.125)]), leather,
		Vector3(0.0, -0.10, 0), Vector3(1.0, 1, 0.55))
	var strap := TorusMesh.new()
	strap.inner_radius = 0.05
	strap.outer_radius = 0.062
	Felt.add(bag, strap, leather, Vector3(0, -0.09, 0), Vector3(1, 1, 1.4), Vector3(90, 0, 0))
	Felt.button(bag, Vector3(0, -0.15, -0.05), Vector3(-90, 0, 0), 0.02, Color("f3b63f"))

	flop("neck1", "head", 0.14, 2.0, 0.28, 0.3, SkeletonModifier3D.BONE_DIRECTION_MINUS_Z)
	flop("tail1", "tail3", 0.1, 1.2, 0.25, 0.2)
	flop("bun", "bun", 0.12, 1.6, 0.15, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("bag", "bag", 0.15, 0.2, 0.12, 1.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)


func _build_head(felt: Material, smooth: Material, cream: Material) -> void:
	var head := holder("head")
	Felt.add(head, Felt.ball(0.125), felt, Vector3(0, 0.035, -0.02), Vector3(1.05, 0.92, 1.0))
	Felt.add(head, Felt.ball(0.10), smooth, Vector3(0, -0.02, -0.15), Vector3(1.05, 0.68, 1.25))
	Felt.add(head, Felt.ball(0.085), cream, Vector3(0, -0.055, -0.13), Vector3(1.0, 0.45, 1.25))
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.011), Felt.material(Color("5b3d80"), false), Vector3(0.032 * side, 0.01, -0.265))
		Felt.add(head, Felt.ball(0.032), Felt.material(Color("f08aa0"), false), Vector3(0.1 * side, -0.015, -0.13), Vector3(0.5, 1, 1))
		var eye := add_eye(head, Vector3(0.068 * side, 0.075, -0.11), 0.062, Vector3(0.1, -0.2 * side, 0))
		eye.add_lid(smooth, 0.2, -0.3 * side)
		var rim := TorusMesh.new()
		rim.inner_radius = 0.066
		rim.outer_radius = 0.081
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("eda92b")
		gold.roughness = 0.3
		Felt.add(head, rim, gold, Vector3(0.075 * side, 0.07, -0.165), Vector3.ONE, Vector3(84, -8 * side, 0))
		Felt.add(head, Felt.ball(0.02), gold, Vector3(0.125 * side, -0.05, 0.0)) # Earrings.
	# Curls: a cap of felt balls, and a loose bun.
	var silver := Felt.material(Color("e6e3ee"))
	for i in 9:
		var angle := PI * (i / 8.0) - PI / 2
		Felt.add(head, Felt.ball(0.05), silver, Vector3(sin(angle) * 0.115, 0.125 - absf(sin(angle)) * 0.05, 0.015 - cos(angle) * 0.045))
	Felt.add(head, Felt.ball(0.11), silver, Vector3(0, 0.08, 0.045))
	var bun := holder("bun")
	Felt.add(bun, Felt.ball(0.075), silver, Vector3(0, 0.03, 0.02))
	Felt.add(bun, Felt.ball(0.022), Felt.material(Color("c93c55"), false), Vector3(0.06, 0.07, -0.02))
	Felt.add(bun, Felt.pill(0.009, 0.24), Felt.material(Color("c98a4b"), false), Vector3(0, 0.04, 0.02), Vector3.ONE, Vector3(0, 0, 62))
