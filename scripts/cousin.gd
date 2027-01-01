class_name Cousin
extends Kin
## Estela's little cousins, sculpted by art/cousin0.py to cousin2.py after their sheet: a horned
## mastermind, a long-necked lookout with her tongue out, and the accomplice, who has cake on her face.

enum { MASTERMIND, LOOKOUT, ACCOMPLICE }

## Where each one's eyes sit, how big they are, and how big the pupils.
const EYES := [[Vector3(0.07875, 0.600, -0.105), 0.05287, 0.42], [Vector3(0.05106, 0.880, -0.052), 0.0465, 0.36], [Vector3(0.07191, 0.560, -0.105), 0.05830, 0.44]]
## The five faces on their sheet, in its order, for each.
const LOOKS_OF := [
	[{"mood": &"innocent"}, {"mood": &"scheming"}, {"mood": &"rest", "hold": {"up_r": 0.6, "up_l": -0.2}}, {"mood": &"laughing", "hold": {"jaw": -0.2}}, {"mood": &"startled"}],
	[{"mood": &"innocent"}, {"mood": &"silly"}, {"mood": &"startled"}, {"mood": &"delighted"}, {"mood": &"hopeful", "hold": {"jaw": 0.3, "round_o": 0.3}}],
	[{"mood": &"innocent"}, {"mood": &"guilty"}, {"mood": &"stuffed"}, {"mood": &"laughing", "hold": {"jaw": -0.56, "press": 0.3}, "tears": true}, {"mood": &"startled"}],
]
const OWN := {
	&"innocent": {"smile": 0.55, "cheek": 0.25, "up": 0.35, "inner": 0.35, "look": Vector2(0.35, 0.15)},
	&"scheming": {"smile": 0.35, "smile_l": 1.0, "cheek": 0.3, "lid": 0.42, "under": 0.25, "inner": -0.9, "outer": 0.3, "up": -0.35, "look": Vector2(0.45, 0.0)},
	&"silly": {"smile": 0.8, "cheek": 0.4, "up_l": 0.8, "up_r": 0.1, "lid": 0.12, "look": Vector2(0.3, 0.2)},
	&"guilty": {"wave": 1.0, "press": 0.35, "inner": 1.0, "up": 0.3, "lid": 0.15, "look": Vector2(0.9, -0.1)},
	&"stuffed": {"puff": 1.0, "press": 0.5, "pucker": 0.3, "up": 0.4, "inner": 0.4, "look": Vector2(0.0, 0.1)},
	&"hungry": {"smile": 0.8, "jaw": 0.55, "up": 0.7, "raise": 0.5, "pupil": 1.15},
}

var which := 0
## Arms in the air, tongue out.
var wild := false

var LOOKS: Array


static func create(index: int) -> Cousin:
	var cousin := Cousin.new()
	cousin.which = index
	cousin.clock = index * 1.7
	return cousin


func _ready() -> void:
	scale = Vector3.ONE * 0.5 # Sculpted at twice their size.
	LOOKS = LOOKS_OF[which]
	wear("cousin%d" % which)
	finish_bones()
	add_eyes(EYES[which][0], EYES[which][1], EYES[which][2])
	face.moods.merge(OWN, true)
	if which != LOOKOUT:
		for feeling: StringName in face.moods: # Rosy cheeks, whatever they are up to.
			face.moods[feeling] = face.moods[feeling].duplicate()
			face.moods[feeling].blush = 0.35 * (0.25 if face.moods[feeling].get("round_o", 0.0) > 0.3 else 1.0) # A round mouth pulls the cheeks in.
	flop("tail1", "tail3", 0.08, 1.6, 0.2, 0.0)
	flop("pom", "pom", 0.06, 1.8, 0.18, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	match which:
		MASTERMIND:
			for side: int in [-1, 1]:
				flop("frill%d" % side, "frill%d" % side, 0.16, 2.6, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_X if side > 0 else SkeletonModifier3D.BONE_DIRECTION_MINUS_X)
		LOOKOUT:
			flop("neck1", "neck1", 0.14, 4.0, 0.3, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
			flop("tongue1", "tongue2", 0.035, 1.0, 0.18, 0.15, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
			flop("skirt", "skirt", 0.15, 1.5, 0.18, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
			flop("ruff", "ruff", 0.06, 2.0, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()


## Their trimmings take sides: the frill flares when a plan comes together, the tongue wags,
## and the plates stand up in a fright and wilt with guilt.
func react(_delta: float) -> void:
	var fright := clampf(shows("raise"), 0.0, 1.0)
	var plotting := clampf(-shows("inner"), 0.0, 1.0)
	var low := clampf(shows("inner") * (shows("wave") + shows("chin") + shows("frown")), 0.0, 1.0)
	var laugh := clampf(shows("jaw") * shows("smile"), 0.0, 1.0)
	match which:
		MASTERMIND:
			for side: int in [-1, 1]:
				turn("frill%d" % side, Vector3(0, (0.35 * fright + 0.28 * plotting - 0.25 * low + 0.06 * laugh * sin(clock * 15.0)) * side, 0))
		LOOKOUT:
			var out := 1.0 - 0.999 * clampf(maxf(fright, shows("round_o")) + (0.0 if wild or face.mood in [&"silly", &"delighted", &"laughing", &"hungry"] else 1.0), 0.0, 1.0)
			skeleton.set_bone_pose_scale(skeleton.find_bone("tongue1"), Vector3.ONE * out)
			turn("tongue1", Vector3(0, 0, 0.5 * laugh * sin(clock * 11.0)))
		ACCOMPLICE:
			for side: int in [-1, 1]:
				for i in 3:
					turn("fan%d_%d" % [side, i], Vector3(0, 0, (-0.22 * low + 0.14 * fright * (1 - i)) * side + 0.05 * laugh * sin(clock * 15.0 + i)))
					skeleton.set_bone_pose_scale(skeleton.find_bone("fan%d_%d" % [side, i]), Vector3.ONE * (1.0 + 0.16 * fright - 0.10 * low))


func act(delta: float) -> void:
	if posing:
		return
	var way := toward_cause()
	var beat := sin(clock * 5.2)
	var sway := sin(clock * 2.3)
	var rise := 0.0
	aim("hips", Vector3.ZERO)
	aim("hat", Vector3(0.04 * beat, 0, 0.05 * sway))
	for side: int in [-1, 1]:
		aim_arm(side, 0.0, 0.0, 0.0)
	if wild:
		rise = absf(beat) * 0.03
		aim("chest", Vector3(0.12, 0, sway * 0.10))
		aim("neck", Vector3(0, 0, beat * 0.16))
		aim("head", Vector3(0.10, 0, -beat * 0.10))
		for side: int in [-1, 1]:
			aim_arm(side, 0.3, 2.0 + sin(clock * 14.0 + side) * 0.35, 0.3)
		face.mood = &"laughing" if which == MASTERMIND else &"delighted"
	else:
		match mood:
			Mood.WAITING:
				_wait(beat, sway)
			Mood.MET:
				rise = (beat + 1.0) * 0.025
				aim("chest", Vector3(0.09, 0, 0.05 * sway))
				aim("neck", Vector3(0.06, 0, 0.08 * sway))
				aim("head", Vector3(0.06, 0, -0.10 * sway))
				for side: int in [-1, 1]:
					aim_arm(side, 0.3, 1.7 + beat * 0.25, 0.3, -0.3)
				face.mood = &"delighted"
			Mood.UNMET: # Cake, over there. Both hands out.
				if not way:
					way = Vector3.FORWARD
				rise = -0.02
				aim("chest", lean(way, 0.26 + 0.04 * beat))
				aim("neck", lean(way, 0.12 if which != LOOKOUT else 0.30))
				aim("head", Vector3(0.16, -0.60 * way.x, 0))
				for side: int in [-1, 1]:
					aim_arm(side, 1.45 + 0.16 * sin(clock * 9.0 + side), 0.08, 0.35)
				face.mood = &"hungry"
			Mood.LIMP:
				rise = -0.05
				aim("chest", Vector3(-0.30, 0, 0.06 * (which - 1)))
				aim("neck", Vector3(-0.35, 0, 0.16))
				aim("head", Vector3(-0.12, 0, 0.20))
				for side: int in [-1, 1]:
					aim_arm(side, 0.45, 0.10, 0.1)
				face.mood = &"asleep"
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))


## Up to something, each in their own way.
func _wait(beat: float, sway: float) -> void:
	match which:
		MASTERMIND: # Rubs his hands together over a plan.
			aim("chest", Vector3(-0.05, 0, 0.03 * sway))
			aim("neck", Vector3(-0.04, 0.10 * sway, -0.06))
			aim("head", Vector3(-0.04, 0.12 * sway, -0.06))
			for side: int in [-1, 1]:
				aim_arm(side, 0.95 + 0.07 * sin(clock * 8.0) * side, -0.18, 0.75, 0.75)
			face.mood = &"scheming"
		LOOKOUT: # Scans the hall like a periscope.
			var scan := tanh(2.8 * sin(clock * 1.3))
			aim("chest", Vector3.ZERO)
			aim("neck", Vector3(0.03 * beat, 0.35 * scan, -0.10 * scan))
			aim("head", Vector3(0, 0.45 * scan, 0.08 * scan))
			face.mood = &"silly" if absf(scan) > 0.9 else &"innocent"
		ACCOMPLICE: # Nothing to see here. Chews.
			aim("chest", Vector3(0, 0, 0.05 * sway))
			aim("neck", Vector3(0, 0.12 * sway, 0.05 * sway))
			aim("head", Vector3(0.05, 0.10 * sway, 0.05))
			for side: int in [-1, 1]:
				aim_arm(side, -0.55, 0.05, -0.1, 0.35)
			aim("tail1", Vector3(0, 0.3 * beat, 0))
			face.mood = &"stuffed" if fmod(clock, 5.0) < 2.2 else &"guilty"
