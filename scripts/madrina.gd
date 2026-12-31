class_name Madrina
extends Relative
## Estela's godmother, a triceratops in her best hat. She gave the cake, and she
## has the receipt, the ribbon and a framed photo to prove it.

const SKIN := Color("d9836b")
const TEAL := Color("1f7f78")
const PURPLE := Color("6a4596")
const GOLD := Color("f3b63f")
const INK := Color("8a6a72")


func _ready() -> void:
	build(SKIN, Color("f6d8b4"), [
		["hat", "head", Vector3(0, 1.03, 0.01)], ["feather", "hat", Vector3(-0.11, 1.10, 0.02)],
		["skirt", "hips", Vector3(0, 0.40, 0.02)], ["receipt", "arm1_3", Vector3(0.21, 0.26, -0.03)],
		["fingers", "arm1_3", Vector3(0.21, 0.28, 0.0)], ["photo", "arm-1_2", Vector3(-0.25, 0.44, -0.02)],
	])
	var teal := Felt.material(TEAL, false)
	var skirt := holder_at_origin("skirt")
	Felt.add(skirt, Felt.lathe([Vector2(0.185, 0.46), Vector2(0.245, 0.36), Vector2(0.285, 0.20), Vector2(0.30, 0.06)], 8, 0.018), teal)
	Felt.stitch_ring(skirt, Vector3(0, 0.10, 0), 0.312, 26, Vector3(0.036, 0.012, 0.012))
	var top := holder_at_origin("chest")
	Felt.add(top, Felt.lathe([Vector2(0.11, 0.71), Vector2(0.18, 0.64), Vector2(0.205, 0.54), Vector2(0.20, 0.44)], 0, 0.0, 28), teal, Vector3(0, 0, 0.025), Vector3(1, 1, 0.92))
	# The sash and its rosette: the same ribbon goes on the cake board and hat.
	var ribbon := Felt.wrapped(Felt.Pattern.STRIPES, GOLD, Color("e2557c"), 16.0)
	Felt.add(top, Felt.hoop(0.185, 0.222), ribbon, Vector3(0, 0.565, 0.015), Vector3(1, 2.3, 0.94), Vector3(0, 0, -40))
	Felt.add(top, Felt.lathe([Vector2(0.0, 0.02), Vector2(0.04, 0.02), Vector2(0.075, 0.0)], 9, 0.012), ribbon, Vector3(-0.105, 0.64, -0.150), Vector3.ONE, Vector3(-72, 0, 0))
	Felt.button(top, Vector3(-0.105, 0.65, -0.178), Vector3(-72, 0, 0), 0.03, GOLD)
	for side: int in [-1, 1]:
		Felt.add(top, Felt.box(Vector3(0.035, 0.13, 0.008)), ribbon, Vector3(-0.105 + 0.026 * side, 0.55, -0.180), Vector3.ONE, Vector3(-4, 0, 12 * side))
		Felt.add(holder("foot%d" % side), Felt.ball(0.075), Felt.material(PURPLE, false), Vector3(0, -0.075, -0.18), Vector3(0.9, 0.55, 1.4))

	var head := build_face(SKIN, Color("f6d8b4"), 0.074)
	var cream := Felt.material(CREAM, false)
	var frill := Felt.lathe([Vector2(0.0, 0.03), Vector2(0.15, 0.024), Vector2(0.225, 0.0)], 9, 0.018, 54)
	Felt.add(head, frill, Felt.material(PURPLE, false), Vector3(0, 0.05, 0.075), Vector3.ONE, Vector3(-68, 0, 0))
	Felt.add(head, frill, Felt.patterned(Felt.Pattern.FLORAL, Color("f2b59a"), Color("e2557c"), 12.0), Vector3(0, 0.055, 0.063), Vector3(0.84, 1, 0.84), Vector3(-68, 0, 0))
	var horn := Felt.lathe([Vector2(0.0, 0.12), Vector2(0.014, 0.11), Vector2(0.026, 0.05), Vector2(0.032, 0.0)], 0, 0.0, 10)
	for side: int in [-1, 1]:
		Felt.add(head, horn, cream, Vector3(0.125 * side, 0.105, -0.05), Vector3.ONE * 0.85, Vector3(-42, 0, -58 * side))
	Felt.add(head, horn, cream, Vector3(0, 0.045, -0.215), Vector3.ONE * 0.55, Vector3(-28, 0, 0))
	Felt.add(head, Felt.hoop(0.052, 0.078), Felt.material(Color("b52f55"), false), Vector3(0, -0.040, -0.155), Vector3(1.2, 0.75, 0.8))
	for eye in eyes:
		eye.add_lid(Felt.material(PURPLE.lightened(0.25), false), 0.15, 0.0)

	# A hat wide enough to need its own chair.
	var hat := Node3D.new()
	hat.rotation = Vector3(0.42, 0, 0.12) # Tipped back, so her face shows.
	hat.position = Vector3(0, -0.01, 0.025)
	holder("hat").add_child(hat)
	var brim := Felt.material(PURPLE, false)
	Felt.add(hat, Felt.lathe([Vector2(0.0, 0.105), Vector2(0.075, 0.10), Vector2(0.115, 0.07), Vector2(0.125, 0.0)], 0, 0.0, 24), brim)
	Felt.add(hat, Felt.lathe([Vector2(0.11, 0.018), Vector2(0.18, 0.022), Vector2(0.245, 0.0), Vector2(0.238, -0.012), Vector2(0.11, 0.0)], 5, 0.018, 40), brim)
	Felt.add(hat, Felt.hoop(0.112, 0.14), ribbon, Vector3(0, 0.03, 0), Vector3(1, 1.5, 1))
	for i in 3:
		Felt.add(hat, Felt.ball(0.034), Felt.material([Color("e2557c"), GOLD, Color("e2694f")][i], false), Vector3(-0.115 + i * 0.012, 0.055, -0.05 + i * 0.05))
	Felt.add(holder("feather"), Felt.leaf(0.045, 0.25, 0.012), Felt.material(Color("4fa7a3"), false), Vector3.ZERO, Vector3.ONE, Vector3(38, 0, 12))

	# The receipt: long, and she has read all of it.
	var receipt := holder("receipt")
	var paper := Felt.material(Color("fff8ea"), false)
	Felt.add(receipt, Felt.box(Vector3(0.095, 0.22, 0.006)), paper, Vector3(0, -0.12, 0))
	for i in 5:
		Felt.add(receipt, Felt.box(Vector3([0.06, 0.045, 0.065, 0.05, 0.03][i], 0.009, 0.010)), Felt.material(INK, false), Vector3(-0.005, -0.05 - i * 0.03, 0))
	Felt.add(holder("fingers"), Felt.ball(0.04), Felt.material(SKIN, false), Vector3(0, -0.05, -0.03), Vector3(1.2, 1.0, 0.6))
	# The framed photo of her with the cake, clamped under one arm.
	var photo := holder("photo")
	Felt.add(photo, Felt.box(Vector3(0.02, 0.20, 0.24)), Felt.shiny(GOLD), Vector3(-0.01, 0, -0.03))
	Felt.add(photo, Felt.box(Vector3(0.026, 0.15, 0.19)), Felt.material(Color("bfe3dd"), false), Vector3(-0.01, 0, -0.03))
	Felt.add(photo, Felt.box(Vector3(0.032, 0.045, 0.08)), Felt.material(Color("ee94b1"), false), Vector3(-0.01, -0.045, -0.075))
	Felt.add(photo, Felt.box(Vector3(0.032, 0.035, 0.05)), paper, Vector3(-0.01, -0.01, -0.075))
	Felt.add(photo, Felt.ball(0.028), Felt.material(SKIN, false), Vector3(-0.015, 0.0, 0.01))
	Felt.add(photo, Felt.box(Vector3(0.032, 0.012, 0.075)), brim, Vector3(-0.012, 0.028, 0.01))
	merge_parts()
	flop("skirt", "skirt", 0.3, 2.6, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("hat", "hat", 0.12, 2.6, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("feather", "feather", 0.25, 0.9, 0.15, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)


func act(_delta: float) -> void:
	var way := toward_cause()
	aim_arm(-1, 0.05, 0.22, 0.1)
	aim("receipt", Vector3.ZERO)
	match mood:
		Mood.WAITING: # Reads the receipt, again.
			aim_arm(1, 0.85, -0.10, 1.15, 0.25)
			aim("receipt", Vector3(-1.9, 0, sin(clock * 5.0) * 0.06))
			aim("neck", Vector3(-0.40, 0.12, 0.05 + sin(clock * 1.7) * 0.07))
		Mood.MET: # Hand on the cake, chin up, ready for her photo.
			aim("chest", Vector3(0.18, 0, 0))
			aim("neck", Vector3(0.26, 0, -0.10))
			aim_arm(1, 0.25, 1.35, 0.1)
		Mood.UNMET: # Reaches, and opens and shuts her hand.
			var side := way.x if way else 0.6
			aim("hips", lean(way, 0.16) + Vector3(0, clampf(-side, -1, 1) * 0.35, 0))
			aim("chest", lean(way, 0.30))
			aim("neck", lean(way, 0.16))
			aim_arm(1, 1.55 + sin(clock * 5.0) * 0.06, 0.45, 0.0)
			aim("arm1_3", Vector3(0.15, 0, 0))
			aim("fingers", Vector3(0.9 * absf(sin(clock * 6.5)), 0, 0))
			aim("jaw", Vector3(-0.35, 0, 0))
	for eye in eyes:
		eye.droop = {Mood.WAITING: 0.3, Mood.MET: 0.12, Mood.UNMET: 0.0, Mood.LIMP: 0.6}[mood]
