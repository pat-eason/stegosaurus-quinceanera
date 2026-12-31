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
		["lip-1", "head", Vector3(-0.076, 0.88, -0.204)], ["lip1", "head", Vector3(0.076, 0.88, -0.204)],
		["lip", "head", Vector3(0, 0.88, -0.215)],
		["skirt", "hips", Vector3(0, 0.40, 0.02)], ["receipt", "arm1_3", Vector3(0.21, 0.26, -0.03)],
		["fingers", "arm1_3", Vector3(0.21, 0.28, 0.0)], ["photo", "arm-1_2", Vector3(-0.25, 0.44, -0.02)],
	])
	var teal := Felt.material(TEAL, false)
	var skirt := holder_at_origin("skirt")
	Felt.add(skirt, Felt.lathe([Vector2(0.19, 0.49), Vector2(0.245, 0.36), Vector2(0.285, 0.20), Vector2(0.30, 0.06)], 8, 0.018), teal)
	Felt.stitch_ring(skirt, Vector3(0, 0.10, 0), 0.312, 26, Vector3(0.036, 0.012, 0.012))
	var top := holder_at_origin("chest")
	Felt.add(top, Felt.lathe([Vector2(0.11, 0.71), Vector2(0.18, 0.64), Vector2(0.205, 0.54), Vector2(0.20, 0.41)], 0, 0.0, 28), teal, Vector3(0, 0, 0.025), Vector3(1, 1, 0.92))
	# The sash and its rosette: the same ribbon goes on the cake board and hat.
	var ribbon := Felt.wrapped(Felt.Pattern.STRIPES, GOLD, Color("e2557c"), 16.0)
	Felt.add(top, Felt.hoop(0.185, 0.222), ribbon, Vector3(0, 0.565, 0.015), Vector3(1, 2.3, 0.94), Vector3(0, 0, -40))
	Felt.add(top, Felt.lathe([Vector2(0.0, 0.02), Vector2(0.04, 0.02), Vector2(0.075, 0.0)], 9, 0.012), ribbon, Vector3(-0.105, 0.64, -0.150), Vector3.ONE, Vector3(-72, 0, 0))
	Felt.button(top, Vector3(-0.105, 0.65, -0.178), Vector3(-72, 0, 0), 0.03, GOLD)
	for side: int in [-1, 1]:
		Felt.add(top, Felt.box(Vector3(0.035, 0.13, 0.008)), ribbon, Vector3(-0.105 + 0.026 * side, 0.55, -0.180), Vector3.ONE, Vector3(-4, 0, 12 * side))
		Felt.add(holder("foot%d" % side), Felt.ball(0.075), Felt.material(PURPLE, false), Vector3(0, -0.075, -0.18), Vector3(0.9, 0.55, 1.4))

	var head := build_face(SKIN, Color("f6d8b4"), 0.081)
	var cream := Felt.material(CREAM, false)
	var frill := Felt.lathe([Vector2(0.0, 0.03), Vector2(0.15, 0.024), Vector2(0.225, 0.0)], 9, 0.018, 54)
	Felt.add(head, frill, Felt.material(PURPLE, false), Vector3(0, 0.05, 0.075), Vector3.ONE, Vector3(-68, 0, 0))
	Felt.add(head, frill, Felt.patterned(Felt.Pattern.FLORAL, Color("f2b59a"), Color("e2557c"), 12.0), Vector3(0, 0.055, 0.063), Vector3(0.84, 1, 0.84), Vector3(-68, 0, 0))
	var horn := Felt.lathe([Vector2(0.0, 0.12), Vector2(0.014, 0.11), Vector2(0.026, 0.05), Vector2(0.032, 0.0)], 0, 0.0, 10)
	for side: int in [-1, 1]:
		Felt.add(head, horn, cream, Vector3(0.136 * side, 0.088, -0.094), Vector3.ONE, Vector3(-46, 0, -51 * side))
	Felt.add(head, horn, cream, Vector3(0, 0.045, -0.215), Vector3.ONE * 0.62, Vector3(-28, 0, 0))
	for side: int in [-1, 1]:
		var eye := eyes[0 if side < 0 else 1]
		eye.position = Vector3(0.082 * side, 0.102, -0.124)
		eye.add_lid(Felt.material(PURPLE.lightened(0.18), false), 0.05, -0.12 * side)
		Felt.add(top, Felt.ball(0.048), teal, Vector3(0.17 * side, 0.646, 0.006))
		Felt.add(head, Felt.ball(0.026), Felt.shiny(GOLD), Vector3(0.147 * side, -0.027, -0.03))
	tube([[Vector3(-0.078, 0.864, -0.256), 0.005, 0.005], [Vector3(-0.04, 0.845, -0.263), 0.009, 0.009],
		[Vector3(0, 0.84, -0.265), 0.011, 0.011], [Vector3(0.04, 0.845, -0.263), 0.009, 0.009],
		[Vector3(0.078, 0.864, -0.256), 0.005, 0.005]], ["lip-1", "lip", "lip1"], Felt.material(Color("982342"), false), 8, 3)

	# A hat wide enough to need its own chair.
	var hat := Node3D.new()
	hat.rotation = Vector3(0.51, 0, 0.10) # Tipped back, so her face shows.
	hat.position = Vector3(0, -0.024, 0.06)
	holder("hat").add_child(hat)
	var brim := Felt.material(PURPLE, false)
	Felt.add(hat, Felt.lathe([Vector2(0.0, 0.105), Vector2(0.075, 0.10), Vector2(0.115, 0.07), Vector2(0.125, 0.0)], 0, 0.0, 24), brim)
	Felt.add(hat, Felt.lathe([Vector2(0.11, 0.018), Vector2(0.18, 0.022), Vector2(0.245, 0.0), Vector2(0.238, -0.012), Vector2(0.11, 0.0)], 5, 0.018, 40), brim)
	Felt.add(hat, Felt.hoop(0.112, 0.14), ribbon, Vector3(0, 0.03, 0), Vector3(1, 1.5, 1))
	for i in 3:
		Felt.add(hat, Felt.ball(0.034), Felt.material([Color("e2557c"), GOLD, Color("e2694f")][i], false), Vector3(-0.115 + i * 0.012, 0.055, -0.05 + i * 0.05))
	Felt.add(holder("feather"), Felt.leaf(0.052, 0.182, 0.018), Felt.material(Color("4fa7a3"), false), Vector3.ZERO, Vector3.ONE, Vector3(24, 62, 48))

	# The receipt: long, and she has read all of it.
	var receipt := holder("receipt")
	var paper := Felt.material(Color("fff8ea"), false)
	Felt.add(receipt, Felt.box(Vector3(0.105, 0.21, 0.006)), paper, Vector3(0, -0.12, 0))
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


func act(delta: float) -> void:
	var way := toward_cause()
	var beat := sin(clock * 5.0)
	var lids := 0.0
	var rise := 0.0
	aim("hips", Vector3.ZERO)
	aim_arm(-1, 0.12, 0.22, 0.1)
	match mood:
		Mood.WAITING: # Reads the receipt, again.
			aim_arm(1, 0.94, -0.06, 1.51, 0.25)
			aim("receipt", Vector3(-2.25, 0, beat * 0.09))
			aim("neck", Vector3(0.09, -0.12, 0.10 + sin(clock * 1.7) * 0.06))
			lids = 0.04
		Mood.MET: # Poses for her portrait, both arms spread.
			rise = 0.016 * (1.0 + beat)
			aim("chest", Vector3(0.18 + beat * 0.06, 0, -0.05))
			aim("neck", Vector3(0.22, 0, 0.12))
			aim_arm(1, 0.1, 1.42, 0.1, -1.68 + beat * 0.12)
			aim("photo", Vector3(0.06, 1.55, PI))
			aim("receipt", Vector3(-0.46, 0.05, -0.14))
			aim_arm(-1, 0.08, 1.44, -0.22, -1.52)
		Mood.UNMET: # Reaches for the cake, opening and shutting her hand.
			rise = -0.066
			# Even trouble straight ahead calls for a sideways lean.
			var side := -1.0 if way.x < 0 else 1.0
			var tilt := Vector3(side * maxf(absf(way.x), 0.77), 0, way.z * 0.52)
			aim("chest", lean(tilt, 0.36) + Vector3(0, -0.24 * way.x, 0))
			aim("neck", lean(tilt, 0.27))
			aim("head", Vector3(0.29, -0.26 * way.x, 0.10 * tilt.x))
			aim_arm(1, 1.49 + beat * 0.06, -0.20 + 0.06 * way.x, 0.0)
			aim("receipt", Vector3(-1.4, 0, -0.35))
			aim("fingers", Vector3(0.9 * absf(sin(clock * 6.5)), 0, 0))
			aim("jaw", Vector3(-0.35, 0, 0))
		Mood.LIMP:
			rise = -0.089
			aim("chest", Vector3(-0.41, 0, 0.12))
			aim("neck", Vector3(-0.98, 0, 0.37))
			aim("head", Vector3(0.46, 0, 0.29))
			for side: int in [-1, 1]:
				aim_arm(side, 0.80, 0.27, -0.04)
			lids = 0.96

	# Pull the corners down around the snout when something is wrong.
	var pout := 1.0 if mood == Mood.UNMET else 0.0
	aim("lip", Vector3(0.28 * pout, 0, 0))
	for side: int in [-1, 1]:
		aim("lip%d" % side, Vector3(-0.58 * pout, 0, 0))

	# Keep the feet planted through the bounce and slump.
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))
	for eye in eyes:
		eye.droop = lids

	# A spin in place moves the two shoulders in opposite directions.
	var facing := global_basis.orthonormalized()
	var yaw := (_last_basis.inverse() * facing).get_euler().y if clock > delta else 0.0
	_last_basis = facing
	var lag := clampf(yaw * 0.05 / maxf(delta, 0.001), -0.8, 0.8)
	for side: int in [-1, 1]:
		var arm := "arm%d_1" % side
		aim(arm, _aims[arm] + Vector3(-lag * side, -lag, 0))
