class_name Papa
extends Relative
## Estela's father, sculpted by art/papa.py: her green and orange, a tight tuxedo, and a shoebox with
## four heels sticking out that he must get to her.

const GREEN := Color("6e8c50")
const ROSE := Color("ee6d8d")


func _ready() -> void:
	wear("papa")
	finish_bones()
	var head := holder_at_origin("head")
	for side: int in [-1, 1]:
		add_eye(head, Vector3(0.069 * side, 0.998, -0.128), 0.061, Vector3(0.08, -0.22 * side, 0)).add_lid(Felt.material(GREEN, false), 0.0, -0.10 * side)
	for i in 4:
		flop("plate%d" % i, "plate%d" % i, 0.14, 3.4, 0.26, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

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
