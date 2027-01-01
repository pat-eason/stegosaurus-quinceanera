class_name Tia
extends Kin
## Estela's aunt, sculpted by art/tia.py after her sheet: painted lips, a beehive of yarn and stripes
## to the hem. Everything she owns is striped, and she will not stand next to dots.

const BERRY := Color("bf2a66")
const CLASH_REACH := 1.45
## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"haughty"}, {"mood": &"smug"}, {"mood": &"suspicious"}, {"mood": &"startled", "hold": {"smile": 0.5, "up": -0.5}},
	{"mood": &"sad", "hold": {"frown": -0.6}}, {"mood": &"laughing"}, {"mood": &"delighted"}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.14, "up": 0.3, "smile": -0.4}}]
const OWN := {
	&"haughty": {"smile": 0.35, "press": 0.2, "lid": 0.50, "under": 0.10, "up": 0.10, "outer": 0.25, "look": Vector2(-0.7, 0.0)},
	&"smug": {"smile": 0.75, "smile_l": 1.0, "cheek": 0.45, "lid": 0.36, "under": 0.20, "inner_r": -0.5, "up_r": -0.25, "up_l": 0.45, "look": Vector2(0.7, 0.0)},
	&"suspicious": {"press": 0.35, "smile": 0.20, "lid": 0.46, "under": 0.22, "inner_r": -0.9, "up_r": -0.45, "up_l": 0.35, "furrow": 0.5, "look": Vector2(0.7, 0.0)},
	&"affronted": {"frown": 0.75, "press": 0.35, "lid": 0.28, "under": 0.2, "inner": -0.9, "outer": 0.4, "up": -0.35, "furrow": 0.9, "scrunch": 0.5},
}


func _ready() -> void:
	wear("tia")
	finish_bones()
	add_eyes(Vector3(0.06138, 0.905, -0.060), 0.03825, 0.46)
	face.moods.merge(OWN, true)
	for feeling: StringName in face.moods: # Heavy painted lids and rouge, whatever she feels.
		face.moods[feeling] = face.moods[feeling].duplicate()
		face.moods[feeling].blush = 0.45 * (0.25 if face.moods[feeling].get("round_o", 0.0) > 0.3 else 1.0) # A round mouth pulls the cheeks in.
		face.moods[feeling].lid = minf(float(face.moods[feeling].get("lid", 0.0)) + 0.36, 1.02)
	merge_parts()
	flop("crest", "crest", 0.14, 2.6, 0.24, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("skirt", "skirt", 0.3, 2.4, 0.25, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("bag", "bag", 0.15, 0.3, 0.14, 0.9, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)


func carry(fan: bool, purse: bool) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("fan"), Vector3.ONE * (1.0 if fan else 0.001))
	skeleton.set_bone_pose_scale(skeleton.find_bone("bag"), Vector3.ONE * (1.0 if purse else 0.001))


func act(delta: float) -> void:
	if posing:
		carry(false, false)
		return
	carry(mood != Mood.LIMP, true)
	var way := toward_cause()
	var beat := sin(clock * 5.0)
	var rise := 0.0
	face.mood = &"haughty"
	aim("hips", Vector3.ZERO)
	aim("fan", Vector3.ZERO)
	aim_arm(-1, 0.35, 0.05, 1.15, 0.30)
	match mood:
		Mood.WAITING: # Fans herself and looks down her nose.
			var flutter := sin(clock * 11.0)
			aim("chest", Vector3.ZERO)
			aim("neck", Vector3(0.06, 0.12, 0.05))
			aim("head", Vector3(0.06, 0.10, 0.03))
			aim_arm(1, 0.75, 0.05, 1.25 + flutter * 0.05, 0.25)
			aim("fan", Vector3(-1.5, 0.25 + flutter * 0.30, 0))
		Mood.MET: # A flourish of the fan, with the other elbow cocked.
			rise = 0.016 * (1.0 + beat)
			aim("chest", Vector3(0.10 + beat * 0.05, 0.16, 0.12))
			aim("neck", Vector3(0.10, -0.10, -0.12))
			aim("head", Vector3(0.05, 0, -0.06))
			aim_arm(1, 0.2, 1.75, 0.35, -0.7 + beat * 0.14)
			aim_arm(-1, -0.12, 0.80, 0.28, 1.5)
			aim("fan", Vector3(-0.3, 0, -1.2 + beat * 0.3))
			face.mood = &"delighted"
		Mood.UNMET:
			rise = -0.04
			# Even trouble straight ahead calls for a sideways lean.
			var side := -1.0 if way.x < 0 else 1.0
			var tilt := Vector3(side * maxf(absf(way.x), 0.77), 0, way.z * 0.52)
			face.mood = &"affronted"
			if way and to_local(cause).length() < CLASH_REACH: # Dots! Hides behind her fan.
				aim("chest", lean(tilt, -0.24) + Vector3(-0.08, 0, 0))
				aim("neck", lean(tilt, -0.24))
				aim("head", Vector3(0.10, -way.x * 0.48, -tilt.x * 0.24))
				aim_arm(1, 1.1, -0.10, 1.3, 0.5)
				aim_arm(-1, 0.9, -0.10, 1.1, 0.6)
				aim("fan", Vector3(-2.3, 0, 0.2 + beat * 0.1))
			else: # Points the fan at the stripes she wants.
				face.mood = &"suspicious"
				aim("chest", lean(tilt, 0.24))
				aim("neck", lean(tilt, 0.24))
				aim("head", Vector3(0.10, -way.x * 0.36, tilt.x * 0.22))
				aim_arm(1, 1.9, 0.06, 0.25, 0.35)
				aim_arm(-1, 0.1, 0.8, 0.0, 1.5)
				aim("fan", Vector3(-1.9, 0, beat * 0.18))
		Mood.LIMP:
			rise = -0.08
			aim("chest", Vector3(-0.44, 0, -0.15))
			aim("neck", Vector3(-0.60, 0, -0.20))
			aim("head", Vector3(-0.10, 0, -0.25))
			for side: int in [-1, 1]:
				aim_arm(side, 0.70, 0.25, 0.02)
			face.mood = &"asleep"

	# Keep the heels planted through the bounce and slump.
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
