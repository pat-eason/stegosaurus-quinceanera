class_name Madrina
extends Kin
## Estela's godmother, sculpted by art/madrina.py after her sheet: a triceratops in her best hat. She gave
## the cake, and she has the receipt and a framed portrait of it to prove it.

const TEAL := Color("1f7f78")
const PURPLE := Color("6a4596")
const GOLD := Color("f3b63f")
## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"gracious"}, {"mood": &"modest"}, {"mood": &"expectant"}, {"mood": &"startled"},
	{"mood": &"touched"}, {"mood": &"laughing"}, {"mood": &"delighted"}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.16, "up": 0.4, "smile": -0.3}}]
const OWN := {
	&"gracious": {"smile": 0.60, "cheek": 0.30, "lid": 0.40, "up": 0.10, "look": Vector2(0.7, 0.0)},
	&"modest": {"smile": 0.50, "cheek": 0.35, "lid": 1.02, "under": 0.94, "up": 0.30},
	&"expectant": {"smile": 0.70, "cheek": 0.30, "lid": 0.20, "up": 0.55, "outer": 0.25, "look": Vector2(0.5, 0.1)},
	&"touched": {"smile": 0.40, "press": 0.2, "lid": 0.12, "inner": 1.0, "up": 0.35, "outer": -0.4, "under": 0.3},
	&"wronged": {"frown": 0.85, "lid": 0.25, "inner": 0.8, "up": 0.2, "furrow": 0.6, "jaw": 0.10},
}


func _ready() -> void:
	wear("madrina")
	finish_bones()
	add_eyes(Vector3(0.06366, 0.838, -0.078), 0.04250, 0.50)
	face.moods.merge(OWN, true)
	for feeling: StringName in face.moods: # Powdered and rouged, whatever she feels.
		face.moods[feeling] = face.moods[feeling].duplicate()
		face.moods[feeling].blush = 0.8 * (0.25 if face.moods[feeling].get("round_o", 0.0) > 0.3 else 1.0) # A round mouth pulls the cheeks in.
		face.moods[feeling].lid = minf(float(face.moods[feeling].get("lid", 0.0)) + 0.14, 1.02)
	merge_parts()
	skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * 1.13) # Her sheet gives her a grand head.
	flop("hat", "hat", 0.10, 4.0, 0.3, 0.0)
	flop("feather", "feather", 0.22, 1.4, 0.16, 0.1)
	flop("skirt", "skirt", 0.3, 2.4, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("rosette", "rosette", 0.06, 2.6, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Z)


func carry(receipt: bool, photo: bool) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("receipt"), Vector3.ONE * (1.0 if receipt else 0.001))
	skeleton.set_bone_pose_scale(skeleton.find_bone("photo"), Vector3.ONE * (1.0 if photo else 0.001))


func act(delta: float) -> void:
	if posing:
		carry(false, false)
		return
	carry(mood != Mood.LIMP, mood == Mood.MET)
	var way := toward_cause()
	var beat := sin(clock * 5.0)
	face.mood = &"gracious"
	var rise := 0.0
	aim("hips", Vector3.ZERO)
	aim_arm(-1, 0.12, 0.22, 0.1)
	match mood:
		Mood.WAITING: # Reads the receipt, again.
			aim_arm(1, 0.94, -0.06, 1.51, 0.25)
			aim("receipt", Vector3(-2.25, 0, beat * 0.09))
			aim("neck", Vector3(0.09, -0.12, 0.10 + sin(clock * 1.7) * 0.06))
			face.mood = &"expectant" if fmod(clock, 6.0) > 4.0 else &"gracious"
		Mood.MET: # Poses for her portrait, both arms spread.
			rise = 0.016 * (1.0 + beat)
			face.mood = &"delighted"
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
			face.mood = &"wronged"
		Mood.LIMP:
			rise = -0.089
			aim("chest", Vector3(-0.41, 0, 0.12))
			aim("neck", Vector3(-0.98, 0, 0.37))
			aim("head", Vector3(0.46, 0, 0.29))
			for side: int in [-1, 1]:
				aim_arm(side, 0.80, 0.27, -0.04)
			face.mood = &"asleep"

	# Keep the feet planted through the bounce and slump.
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))

	# A spin in place moves the two shoulders in opposite directions.
	var facing := global_basis.orthonormalized()
	var yaw := (_last_basis.inverse() * facing).get_euler().y if clock > delta else 0.0
	_last_basis = facing
	var lag := clampf(yaw * 0.05 / maxf(delta, 0.001), -0.8, 0.8)
	for side: int in [-1, 1]:
		var arm := "arm%d_1" % side
		aim(arm, _aims[arm] + Vector3(-lag * side, -lag, 0))
