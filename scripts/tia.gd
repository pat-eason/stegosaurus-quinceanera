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
		["lip-1", "head", Vector3(-0.076, 0.88, -0.204)], ["lip1", "head", Vector3(0.076, 0.88, -0.204)],
		["lip", "head", Vector3(0, 0.88, -0.215)],
		["skirt", "hips", Vector3(0, 0.40, 0.02)], ["swatch", "arm1_3", Vector3(0.21, 0.27, -0.02)],
		["bag", "arm-1_2", Vector3(-0.205, 0.47, 0.0)],
	])
	var stripes := Felt.wrapped(Felt.Pattern.STRIPES, CREAM, BERRY, 11.0)
	var berry := Felt.material(BERRY, false)
	# A dress like a bell, with a ruffled hem.
	var skirt := holder_at_origin("skirt")
	Felt.add(skirt, Felt.lathe([Vector2(0.183, 0.485), Vector2(0.225, 0.37), Vector2(0.30, 0.22), Vector2(0.37, 0.08)], 0, 0.0, 44), stripes)
	Felt.add(skirt, Felt.lathe([Vector2(0.355, 0.11), Vector2(0.385, 0.07), Vector2(0.415, 0.02)], 14, 0.022), berry)
	Felt.stitch_ring(skirt, Vector3(0, 0.115, 0), 0.362, 28, Vector3(0.036, 0.012, 0.012))
	Felt.add(skirt, Felt.hoop(0.165, 0.20), berry, Vector3(0, 0.465, 0.02), Vector3(1, 1.3, 0.95))
	var top := holder_at_origin("chest")
	Felt.add(top, Felt.lathe([Vector2(0.135, 0.665), Vector2(0.178, 0.60), Vector2(0.192, 0.52), Vector2(0.192, 0.427)], 0, 0.0, 44), stripes, Vector3(0, 0, 0.025), Vector3(1, 1, 0.9))
	Felt.add(top, Felt.lathe([Vector2(0.12, 0.69), Vector2(0.18, 0.66), Vector2(0.215, 0.62)], 10, 0.018), berry, Vector3(0, 0, 0.02))
	for i in 9: # Big beads.
		var angle := lerpf(-1.9, 1.9, i / 8.0)
		Felt.add(top, Felt.ball(0.027), Felt.shiny(Color("f3b63f")), Vector3(sin(angle) * 0.115, 0.715 - cos(angle) * 0.03, -cos(angle) * 0.115))
	for side: int in [-1, 1]:
		var foot := holder("foot%d" % side)
		Felt.add(foot, Felt.ball(0.075), berry, Vector3(0.02 * side, -0.075, -0.24), Vector3(0.85, 0.55, 1.4))

	var head := build_face(PEACH, Color("f8d9b0"), 0.083)
	var hair := Felt.material(HAIR, false)
	var gold := Felt.shiny(Color("f3b63f"))
	for side: int in [-1, 1]:
		# Fan the lashes out from the corners, clear of the pupils.
		var eye := eyes[0 if side < 0 else 1]
		eye.position = Vector3(0.083 * side, 0.105, -0.119)
		eye.add_lid(Felt.material(Color("3d9c9b"), false), 0.0, -0.11 * side)
		for i in 3:
			Felt.add(head, Felt.pill(0.007, 0.054), hair, Vector3((0.15 + i * 0.015) * side, 0.168 - i * 0.024, -0.14),
				Vector3.ONE, Vector3(-20, 0, (-43 - i * 20) * side))
		Felt.add(head, Felt.ball(0.018), gold, Vector3(0.133 * side, -0.007, -0.028))
		Felt.add(head, Felt.hoop(0.024, 0.037), gold, Vector3(0.14 * side, -0.04, -0.028), Vector3.ONE, Vector3(90, 0, 0))
		Felt.add(top, Felt.ball(0.047), berry, Vector3(0.17 * side, 0.646, 0.006))
	# A bow of cherry lipstick stitched onto her muzzle.
	tube([[Vector3(-0.076, 0.865, -0.258), 0.005, 0.005], [Vector3(-0.033, 0.843, -0.263), 0.014, 0.014],
		[Vector3(0, 0.839, -0.266), 0.01, 0.01], [Vector3(0.033, 0.843, -0.263), 0.014, 0.014],
		[Vector3(0.076, 0.865, -0.258), 0.005, 0.005]], ["lip-1", "lip", "lip1"], Felt.material(Color("b31b46"), false), 8, 3)
	# A swept-back crest that doubles as her hairdo.
	tube([[Vector3(0, 0.95, 0.0), 0.125, 0.12], [Vector3(0, 1.03, 0.03), 0.12, 0.115], [Vector3(-0.06, 1.09, 0.07), 0.09, 0.09],
		[Vector3(-0.16, 1.10, 0.11), 0.085, 0.085], [Vector3(-0.216, 1.06, 0.13), 0.06, 0.06], [Vector3(-0.245, 0.99, 0.12), 0.02, 0.02]], ["head", "crest", "crest2"], hair, 14, 3)
	Felt.add(holder("crest"), Felt.hoop(0.095, 0.125), Felt.material(BERRY, false), Vector3(-0.012, 0.035, 0.02), Vector3(1.08, 1.4, 1.08), Vector3(20, 0, 26))
	Felt.add(head, Felt.ball(0.06), hair, Vector3(0.045, 0.145, -0.075), Vector3(1.5, 0.6, 0.9), Vector3(0, 0, -14))

	var bag := holder("bag")
	Felt.add(bag, Felt.lathe([Vector2(0.0, 0.0), Vector2(0.07, -0.005), Vector2(0.10, -0.08), Vector2(0.075, -0.14), Vector2(0.0, -0.145)], 0, 0.0, 24),
		Felt.wrapped(Felt.Pattern.STRIPES, CREAM, BERRY, 7.0), Vector3(-0.03, -0.07, 0), Vector3(1, 1, 0.6))
	Felt.add(bag, Felt.hoop(0.055, 0.07), berry, Vector3(0, -0.055, 0), Vector3(1, 1, 1.3), Vector3(90, 0, 0))
	# A scrap of her dress to hold up against things.
	var swatch := holder("swatch")
	var cloth := Felt.patterned(Felt.Pattern.STRIPES, CREAM, BERRY, 17.0)
	Felt.add(swatch, Felt.box(Vector3(0.14, 0.165, 0.012)), cloth, Vector3(0, -0.09, 0))
	merge_parts()
	flop("crest", "crest2", 0.12, 1.8, 0.2, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("skirt", "skirt", 0.3, 2.4, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("bag", "bag", 0.15, 0.3, 0.14, 0.9, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)


func act(delta: float) -> void:
	var way := toward_cause()
	var beat := sin(clock * 5.0)
	var lids := 0.0
	var rise := 0.0
	aim("hips", Vector3.ZERO)
	match mood:
		Mood.WAITING: # Smooths the pleats, one hand after the other.
			var rub := sin(clock * 3.0)
			aim("neck", Vector3(0.13, 0.12, 0.13 + rub * 0.06))
			aim_arm(1, 0.60 + rub * 0.14, 0.16, 0.31, 0.78)
			aim_arm(-1, 0.40 - rub * 0.14, 0.24, 0.25, 0.44)
			aim("swatch", Vector3(-0.60, 0, 0.66))
			lids = 0.065
		Mood.MET: # A flourish of stripes, with the other elbow cocked.
			rise = 0.016 * (1.0 + beat)
			aim("chest", Vector3(0.12 + beat * 0.055, 0.22, 0.17))
			aim("neck", Vector3(0.24, -0.15, -0.22))
			aim_arm(1, -0.16, 1.83, 0.25, -1.24 + beat * 0.14)
			aim_arm(-1, -0.12, 0.93, 0.28, 1.66)
			aim("swatch", Vector3(-0.43, 0.18, -0.035))
		Mood.UNMET:
			rise = -0.073
			# Even trouble straight ahead calls for a sideways lean.
			var side := -1.0 if way.x < 0 else 1.0
			var tilt := Vector3(side * maxf(absf(way.x), 0.77), 0, way.z * 0.52)
			if way and to_local(cause).length() < CLASH_REACH: # Dots! Shields the dress.
				aim("chest", lean(tilt, -0.30) + Vector3(-0.12, 0, 0))
				aim("neck", lean(tilt, -0.30))
				aim("head", Vector3(0.32, -way.x * 0.48, -tilt.x * 0.36))
				aim_arm(1, 1.0, -0.15, 1.1, 0.7)
				aim_arm(-1, 1.0, -0.15, 1.1, 0.7)
				aim("swatch", Vector3(-2.0, 0, 0.8))
				aim("jaw", Vector3(-0.42, 0, 0))
			else: # Holds up the swatch, eyes on the stripes she wants.
				aim("chest", lean(tilt, 0.32))
				aim("neck", lean(tilt, 0.32))
				aim("head", Vector3(0.25, -way.x * 0.36, tilt.x * 0.31))
				aim_arm(1, 2.18, 0.06, 0.25, 0.45)
				aim_arm(-1, 0.1, 0.9, 0.0, 1.6)
				aim("swatch", Vector3(-2.6, 0, beat * 0.18))
		Mood.LIMP:
			rise = -0.112
			aim("chest", Vector3(-0.44, 0, -0.17))
			aim("neck", Vector3(-0.96, 0, -0.26))
			aim("head", Vector3(0.5, 0, -0.35))
			for side: int in [-1, 1]:
				aim_arm(side, 0.74, 0.32, 0.02)
			aim("swatch", Vector3(0.65, 0, -0.64))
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
