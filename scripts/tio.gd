class_name Tio
extends Kin
## Estela's uncle, sculpted by art/tio.py after his sheet: an ankylosaurus under a patchwork quilt with
## three alarm clocks on it. He baked all night, so he sleeps through them. On all fours.

const BROWN := Color("a87443")
const COCOA := Color("3d241c")
## The eight faces on his sheet, in its order.
const LOOKS := [{"mood": &"drowsy"}, {"mood": &"one_eye"}, {"mood": &"nodding"}, {"mood": &"startled", "hold": {"jaw": -0.1}},
	{"mood": &"yawning"}, {"mood": &"bashful"}, {"mood": &"delighted"}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.16, "up": 0.3, "smile": -0.4}}]
const OWN := {
	&"drowsy": {"smile": 0.45, "cheek": 0.2, "lid": 0.72, "under": 0.20, "up": 0.10, "inner": 0.2},
	&"one_eye": {"smile": 0.55, "cheek_r": 0.5, "lid_r": 1.02, "under_r": 0.94, "up_r": -0.2, "inner_r": -0.5, "up_l": 0.7, "lid_l": 0.0},
	&"nodding": {"frown": 0.35, "jaw": 0.22, "round_o": 0.35, "lid": 1.02, "under": 0.80, "inner": 0.8, "up": 0.3},
	&"yawning": {"jaw": 1.0, "round_o": 0.45, "lip_up": 0.3, "lid": 1.0, "under": 1.0, "inner": 0.8, "up": 0.45, "scrunch": 0.8},
	&"bashful": {"smile": 0.45, "cheek": 0.3, "blush": 1.0, "inner": 0.8, "up": 0.3, "lid": 0.10, "look": Vector2(0.0, 0.3)},
	&"longing": {"frown": 0.5, "chin": 0.3, "inner": 1.0, "up": 0.3, "lid": 0.40, "under": 0.2},
}

var asleep := false
## From 0 on his forehead to 1 over his eyes.
var _masked := 0.0


func _ready() -> void:
	wear("tio")
	finish_bones()
	add_eyes(Vector3(0.07189, 0.500, -0.232), 0.03848, 0.42)
	face.moods.merge(OWN, true)
	flop("tail1", "tail3", 0.07, 2.4, 0.3, 0.05)
	flop("pom", "pom", 0.05, 2.2, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("apron", "apron", 0.15, 1.3, 0.18, 0.1, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	for side: int in [-1, 1]:
		flop("brush%d" % side, "curl%d" % side, 0.06, 2.8, 0.26, 0.02)
	merge_parts()


## His mustache sags as he nods off and springs out straight when he wakes with a fright.
## The clocks go off at the same moment. It has never once helped.
func react(delta: float) -> void:
	var shut := clampf(0.5 * (shows("lid_l") + shows("lid_r")), 0.0, 1.0)
	var fright := clampf(shows("raise"), 0.0, 1.0)
	var sad := clampf(shows("frown") + 0.3 * shows("chin"), 0.0, 1.0)
	var glad := shows("smile") - 0.45
	var lift := 0.14 * glad + 0.16 * fright - 0.10 * smoothstep(0.5, 1.0, shut) - 0.26 * sad
	var curl := 0.45 * glad - 0.85 * fright - 0.18 * smoothstep(0.5, 1.0, shut) - 0.45 * sad
	if face.is_talking():
		lift += 0.07 * sin(clock * 13.0)
	# Snores lift it at both ends.
	var puff := maxf(0.0, sin(clock * 2.6)) * 0.28 if asleep or face.mood == &"asleep" else 0.0
	for side: int in [-1, 1]:
		turn("brush%d" % side, Vector3(-puff * 0.5, -0.25 * puff * side, (lift + puff * 0.4) * side))
		turn("curl%d" % side, Vector3(0, -puff * side, (curl + puff) * side))
		skeleton.set_bone_pose_scale(skeleton.find_bone("brush%d" % side), Vector3(1.0 + 0.16 * fright, 1.0 + 0.10 * fright, 1.0))
	for i in 3:
		var ring := fright * sin(clock * 47.0 + i * 2.0)
		turn("clock%d" % i, Vector3(ring * 0.10, 0, ring * 0.16))
	_masked = lerpf(_masked, 1.0 if asleep else 0.0, 1.0 - exp(-9.0 * delta))
	shift("mask", Vector3(0, -0.094, -0.028) * _masked)
	turn("mask", Vector3(-0.42 * _masked, 0, 0))


func act(delta: float) -> void:
	if posing:
		return
	var breath := sin(clock * 2.6)
	var rise := 0.0
	face.mood = &"drowsy"
	aim("hips", Vector3.ZERO)
	for side: int in [-1, 1]:
		aim_arm(side, 0.0, 0.0, 0.0)
	match mood:
		Mood.WAITING: # Nods off, catches himself with one eye, nods off again.
			var nod := smoothstep(0.1, 0.9, -cos(clock * 1.05))
			rise = breath * 0.004
			aim("chest", Vector3(breath * 0.02, 0, 0))
			aim("neck", Vector3(-0.28 * nod, 0, 0.10 * nod))
			aim("head", Vector3(-0.10 * nod, 0, 0.12 * nod))
			aim("hat", Vector3(0, 0, 0.14 * nod))
			face.mood = &"nodding" if nod > 0.75 else &"one_eye" if nod > 0.3 and sin(clock * 1.05) < 0.0 else &"drowsy"
		Mood.MET: # Awake for cake, stamping with one paw.
			rise = absf(sin(clock * 5.0)) * 0.02
			aim("chest", Vector3(0.10, 0, 0))
			aim("neck", Vector3(0.14, 0, sin(clock * 2.5) * 0.08))
			aim("head", Vector3(0.06, 0, 0))
			aim("hat", Vector3(0, 0, sin(clock * 5.0) * 0.12))
			aim_arm(1, 0.75 + sin(clock * 10.0) * 0.18, 0.12, 0.30)
			face.mood = &"delighted"
		Mood.UNMET: # Leans toward the nap he can't have.
			var way := toward_cause()
			if not way:
				way = Vector3.RIGHT
			rise = -0.012
			aim("chest", lean(way, 0.10 + 0.02 * breath))
			aim("neck", Vector3(-0.08, -0.45 * way.x, -0.20 * way.x))
			aim("head", Vector3(0.05, -0.30 * way.x, -0.12 * way.x))
			face.mood = &"yawning" if fmod(clock, 5.0) < 1.5 else &"longing"
		Mood.LIMP:
			rise = -0.06
			aim("chest", Vector3(-0.16, 0, 0.05))
			aim("neck", Vector3(-0.42, 0, 0.22))
			aim("head", Vector3(-0.05, 0, 0.16))
			for side: int in [-1, 1]:
				aim_arm(side, 0.72, 0.30, 0.35)
			face.mood = &"asleep"
	if asleep: # Chin on his paws, mask down.
		rise = -0.075
		aim("chest", Vector3(-0.10 + 0.02 * breath, 0, 0))
		aim("neck", Vector3(-0.10 + 0.05 * breath, 0, 0.10))
		aim("head", Vector3(0.06, 0, 0.10))
		for side: int in [-1, 1]:
			aim_arm(side, 1.15, 0.12, 0.30)
		face.mood = &"asleep"

	# His hind paws stay planted while the front of him sinks.
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))
