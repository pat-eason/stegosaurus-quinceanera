class_name Tia
extends Relative
## Estela's aunt: a crested glamour puss. Everything she owns is striped, and
## she will not stand next to dots.

const PEACH := Color("eba06c")
const BERRY := Color("bf2a66")
const HAIR := Color("4a2338")
const CLASH_REACH := 1.45


func _ready() -> void:
	build(PEACH, Color("f8d9b0"), [
		["crest", "head", Vector3(-0.02, 1.02, 0.03)], ["crest2", "crest", Vector3(-0.11, 1.10, 0.09)],
		["skirt", "hips", Vector3(0, 0.40, 0.02)], ["swatch", "arm1_3", Vector3(0.21, 0.27, -0.02)],
		["bag", "arm-1_2", Vector3(-0.205, 0.47, 0.0)],
	])
	var stripes := Felt.wrapped(Felt.Pattern.STRIPES, CREAM, BERRY, 11.0)
	var berry := Felt.material(BERRY, false)
	# A dress like a bell, with a ruffled hem.
	var skirt := holder_at_origin("skirt")
	Felt.add(skirt, Felt.lathe([Vector2(0.175, 0.47), Vector2(0.225, 0.37), Vector2(0.30, 0.22), Vector2(0.37, 0.08)], 0, 0.0, 44), stripes)
	Felt.add(skirt, Felt.lathe([Vector2(0.355, 0.11), Vector2(0.385, 0.07), Vector2(0.415, 0.02)], 14, 0.022), berry)
	Felt.stitch_ring(skirt, Vector3(0, 0.115, 0), 0.362, 28, Vector3(0.036, 0.012, 0.012))
	Felt.add(skirt, Felt.hoop(0.165, 0.20), berry, Vector3(0, 0.465, 0.02), Vector3(1, 1.3, 0.95))
	var top := holder_at_origin("chest")
	Felt.add(top, Felt.lathe([Vector2(0.135, 0.665), Vector2(0.178, 0.60), Vector2(0.192, 0.52), Vector2(0.185, 0.455)], 0, 0.0, 44), stripes, Vector3(0, 0, 0.025), Vector3(1, 1, 0.9))
	Felt.add(top, Felt.lathe([Vector2(0.12, 0.69), Vector2(0.18, 0.66), Vector2(0.215, 0.62)], 10, 0.018), berry, Vector3(0, 0, 0.02))
	for i in 9: # Big beads.
		var angle := lerpf(-1.9, 1.9, i / 8.0)
		Felt.add(top, Felt.ball(0.027), Felt.shiny(Color("f3b63f")), Vector3(sin(angle) * 0.115, 0.715 - cos(angle) * 0.03, -cos(angle) * 0.115))
	for side: int in [-1, 1]:
		var foot := holder("foot%d" % side)
		Felt.add(foot, Felt.ball(0.075), berry, Vector3(0.02 * side, -0.075, -0.24), Vector3(0.85, 0.55, 1.4))

	var head := build_face(PEACH, Color("f8d9b0"))
	for eye in eyes:
		eye.add_lid(Felt.material(Color("3d9c9b"), false), 0.12, 0.0)
	# Lipstick, and three lashes a side.
	Felt.add(head, Felt.hoop(0.060, 0.084), Felt.material(Color("d2224f"), false), Vector3(0, -0.040, -0.150), Vector3(1.15, 0.8, 0.85))
	for side: int in [-1, 1]:
		for i in 3:
			Felt.add(head, Felt.pill(0.0065, 0.055), Felt.material(HAIR, false), Vector3((0.13 + i * 0.012) * side, 0.155 - i * 0.026, -0.125),
				Vector3.ONE, Vector3(-20, 0, (-50 - i * 22) * side))
		Felt.add(head, Felt.hoop(0.018, 0.034), Felt.shiny(Color("f3b63f")), Vector3(0.145 * side, -0.045, 0.0), Vector3.ONE, Vector3(0, 0, 90))
	# A swept-back crest that doubles as her hairdo.
	var hair := Felt.material(HAIR, false)
	tube([[Vector3(0, 0.95, 0.0), 0.125, 0.12], [Vector3(0, 1.03, 0.03), 0.12, 0.115], [Vector3(-0.06, 1.12, 0.07), 0.10, 0.10],
		[Vector3(-0.16, 1.15, 0.11), 0.085, 0.085], [Vector3(-0.25, 1.10, 0.13), 0.06, 0.06], [Vector3(-0.27, 1.04, 0.12), 0.02, 0.02]], ["head", "crest", "crest2"], hair, 14, 3)
	Felt.add(holder("crest"), Felt.hoop(0.095, 0.125), Felt.material(BERRY, false), Vector3(-0.012, 0.035, 0.02), Vector3(1.08, 1.4, 1.08), Vector3(20, 0, 26))
	Felt.add(head, Felt.ball(0.06), hair, Vector3(0.045, 0.145, -0.075), Vector3(1.5, 0.6, 0.9), Vector3(0, 0, -14))

	var bag := holder("bag")
	Felt.add(bag, Felt.lathe([Vector2(0.0, 0.0), Vector2(0.07, -0.005), Vector2(0.10, -0.08), Vector2(0.075, -0.14), Vector2(0.0, -0.145)], 0, 0.0, 24),
		Felt.wrapped(Felt.Pattern.STRIPES, CREAM, BERRY, 7.0), Vector3(-0.03, -0.07, 0), Vector3(1, 1, 0.6))
	Felt.add(bag, Felt.hoop(0.055, 0.07), berry, Vector3(0, -0.055, 0), Vector3(1, 1, 1.3), Vector3(90, 0, 0))
	# A scrap of her dress to hold up against things.
	var swatch := holder("swatch")
	var cloth := Felt.patterned(Felt.Pattern.STRIPES, CREAM, BERRY, 17.0)
	Felt.add(swatch, Felt.box(Vector3(0.17, 0.20, 0.012)), cloth, Vector3(0, -0.11, 0))
	merge_parts()
	flop("crest", "crest2", 0.12, 1.8, 0.2, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("skirt", "skirt", 0.3, 2.4, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("bag", "bag", 0.15, 0.3, 0.14, 0.9, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)


func act(_delta: float) -> void:
	var way := toward_cause()
	var lids := 0.12
	aim("swatch", Vector3(0, 0, 0))
	match mood:
		Mood.WAITING: # Smooths her skirt.
			var rub := sin(clock * 3.0)
			aim_arm(1, 0.35 + rub * 0.14, 0.30, 0.25)
			aim_arm(-1, 0.35 - rub * 0.14, 0.30, 0.25)
			lids = 0.28
		Mood.MET: # One hip out, one hand behind her head.
			aim("hips", Vector3(0, 0.25, -0.22 + sin(clock * 3.2) * 0.04))
			aim("chest", Vector3(0.10, 0, 0.34))
			aim("neck", Vector3(0.12, 0.2, -0.22))
			aim_arm(1, 0.3, 2.55, 0.5, -1.2)
			aim_arm(-1, -0.25, 0.85, 0.1, 1.5)
			lids = 0.36
		Mood.UNMET:
			lids = 0.0
			if way and to_local(cause).length() < CLASH_REACH: # Dots! Shields the dress.
				aim("hips", lean(way, -0.20))
				aim("chest", lean(way, -0.32) + Vector3(-0.12, 0, 0))
				aim("neck", lean(way, -0.25))
				aim_arm(1, 1.0, -0.15, 1.1, 0.7)
				aim_arm(-1, 1.0, -0.15, 1.1, 0.7)
				aim("jaw", Vector3(-0.5, 0, 0))
			else: # Holds up the swatch, eyes on the stripes she wants.
				aim("chest", lean(way, 0.26))
				aim("neck", lean(way, 0.30))
				aim_arm(1, 2.5, 0.35, 0.25)
				aim_arm(-1, 0.1, 0.9, 0.0, 1.6)
				aim("swatch", Vector3(-2.6, 0, sin(clock * 7.0) * 0.18))
		Mood.LIMP:
			lids = 0.6
	for eye in eyes:
		eye.droop = lids
