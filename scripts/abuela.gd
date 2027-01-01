class_name Abuela
extends Kin
## Estela's grandmother, sculpted by art/abuela.py after her sheet: lilac, in a crocheted shawl and
## an embroidered Sunday dress, with a needle, teal yarn and the slipper cushion she is still sewing.

## The eight faces on her sheet, in its order.
const LOOKS := [{"mood": &"sly"}, {"mood": &"happy", "hold": {"outer_r": 0.9, "up_r": 0.3, "under": 0.1, "lid": 0.25}}, {"mood": &"unimpressed"},
	{"mood": &"startled", "hold": {"round_o": -0.9, "pucker": 0.7, "jaw": -0.28, "up": -0.5, "blush": -0.3}}, {"mood": &"teary", "hold": {"smile": 0.9, "frown": -0.35, "chin": -0.5, "inner": -0.4, "up": -0.2}},
	{"mood": &"laughing", "hold": {"jaw": -0.18, "wide": -0.5, "smile": -0.2}}, {"mood": &"delighted", "hold": {"jaw": -0.1, "round_o": 0.45, "wide": -0.5, "smile": -0.35}}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.24, "up": 0.5, "smile": -0.4, "blush": -0.3}}]
const OWN := {
	&"sly": {"smile": 0.70, "cheek": 0.40, "lid": 0.66, "under": 0.20, "up": 0.10, "look": Vector2(0.55, 0.05)},
	&"unimpressed": {"press": 0.45, "frown": 0.70, "lid": 0.74, "under": 0.20, "inner": -0.35, "outer_r": 0.7, "up": -0.10, "look": Vector2(0.7, 0.0)},
}


func _ready() -> void:
	scale = Vector3.ONE * 0.86 # The family lineup draws her small.
	wear("abuela")
	finish_bones()
	add_eyes(Vector3(0.05966, 0.862, -0.137), 0.041605, 0.44)
	face.gathers = false # Her mouth is the standard. It stays exactly as it is.
	face.moods.merge(OWN, true)
	for feeling: StringName in face.moods: # Round rosy cheeks, whatever she feels, and heavy lids.
		face.moods[feeling] = face.moods[feeling].duplicate()
		face.moods[feeling].blush = 0.8 * (0.25 if face.moods[feeling].get("round_o", 0.0) > 0.3 else 1.0) # A round mouth pulls the cheeks in.
		face.moods[feeling].lid = minf(float(face.moods[feeling].get("lid", 0.0)) + 0.20, 1.02)
	for i in 4:
		flop("plate%d" % i, "plate%d" % i, 0.14, 3.4, 0.26, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	flop("bun", "bun", 0.10, 3.0, 0.24, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	for side: int in [-1, 1]:
		flop("pin%d" % side, "pin%d" % side, 0.10, 3.2, 0.18, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_X if side > 0 else SkeletonModifier3D.BONE_DIRECTION_MINUS_X)
	for i in 12:
		flop("shawl%d" % i, "shawl%d" % i, 0.20, 0.9, 0.13, 0.0, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	merge_parts()


## Her hairpins shoot up when she is surprised, rattle when she is annoyed and sag when she is sad.
## The shawl stirs a little by itself, and swings when she moves.
func react(_delta: float) -> void:
	var fright := clampf(shows("raise") + 0.3 * shows("jaw"), 0.0, 1.0)
	var sad := clampf(shows("inner"), 0.0, 1.0) * clampf(shows("chin") + shows("frown"), 0.0, 1.0)
	var cross := clampf(shows("frown") + shows("press") * 0.5, 0.0, 1.0) * (1.0 - clampf(shows("inner"), 0.0, 1.0))
	var rattle := cross * smoothstep(-0.2, 0.5, sin(clock * 2.3)) * 0.13 # In bursts, like a snake.
	if shows("jaw") > 0.3:
		rattle += 0.05 * shows("smile")
	for side: int in [-1, 1]:
		turn("pin%d" % side, Vector3(0, rattle * sin(clock * 37.0 + side), (0.42 * fright - 0.55 * sad + rattle * sin(clock * 43.0 + 2.0 * side)) * side))
		shift("pin%d" % side, Vector3(0.030 * side, 0.016, 0) * fright)
	for i in 12:
		var around := (i + 0.5) * TAU / 12.0
		var stir := 0.07 * absf(sin(around)) + 0.030 * sin(clock * 1.3 + around * 2.0) + 0.014 * sin(clock * 2.9 - around) # Out over her arms.
		turn("shawl%d" % i, Vector3(stir * cos(around), 0, stir * sin(around)))


## Her sewing. Hidden when her hands are needed for something else.
func sew(cushion: bool, needle: bool) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("cushion"), Vector3.ONE * (1.0 if cushion else 0.001))
	skeleton.set_bone_pose_scale(skeleton.find_bone("needle1"), Vector3.ONE * (1.0 if needle else 0.001))


func act(delta: float) -> void:
	if posing:
		sew(false, false)
		return
	var beat := sin(clock * 5.0)
	var rise := 0.0
	face.mood = &"sly"
	aim("hips", Vector3.ZERO)
	sew(mood == Mood.WAITING or mood == Mood.MET, mood != Mood.LIMP)
	aim_arm(-1, 0.45, 0.0, 0.55, 0.35)
	match mood:
		Mood.WAITING: # A stitch, a pull of the yarn, and a look over her glasses.
			var pull := 0.5 + 0.5 * sin(clock * 3.2)
			aim_arm(1, 0.45 + pull * 0.35, 0.05 + pull * 0.35, 0.75, 0.75 - pull * 0.5)
			aim("chest", Vector3.ZERO)
			aim("neck", Vector3(-0.10, 0.10, 0.05))
			aim("head", Vector3(-0.08 + pull * 0.08, 0.16 - pull * 0.10, 0.05))
		Mood.MET: # Needle aloft, swaying to the music.
			rise = 0.014 * (1.0 + beat)
			aim("chest", Vector3(0.07 + beat * 0.03, 0, beat * 0.06))
			aim("neck", Vector3(0.06, 0, beat * -0.10))
			aim("head", Vector3(0.10, 0, beat * 0.10))
			aim_arm(1, 1.1, 0.75, 0.95 + beat * 0.15, -0.3)
			face.mood = &"delighted"
		Mood.UNMET: # Cranes round whatever stands in her way, not one bit amused.
			var way := toward_cause()
			var side := 1.0 if way.x >= 0 else -1.0
			aim("chest", lean(way, -0.10) + Vector3(0, 0, 0.15 * side))
			aim("neck", Vector3(-0.05, 0, 0.34 * side))
			aim("head", Vector3(0.0, -0.40 * way.x, -0.30 * side))
			aim_arm(1, 0.9 + beat * 0.12, 0.15, 1.0, 0.1)
			aim_arm(-1, 0.15, 0.25, 0.9, 0.7)
			face.mood = &"unimpressed"
		Mood.LIMP:
			rise = -0.07
			aim("chest", Vector3(-0.42, 0, 0.10))
			aim("neck", Vector3(-0.55, 0, 0.25))
			aim("head", Vector3(-0.20, 0, 0.30))
			for side: int in [-1, 1]:
				aim_arm(side, 0.45, 0.10, 0.0)
			face.mood = &"asleep"

	# Keep the slippers planted through the bounce and slump.
	var chest := skeleton.find_bone("chest")
	var target: Vector3 = _rest.chest - _rest.hips + Vector3.UP * rise
	skeleton.set_bone_pose_position(chest, skeleton.get_bone_pose_position(chest).lerp(target, 1.0 - exp(-EAGERNESS * delta)))
