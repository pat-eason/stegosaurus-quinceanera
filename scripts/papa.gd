class_name Papa
extends Kin
## Estela's father, sculpted by art/papa.py after his sheet: her green and orange, a plum tuxedo,
## her slipper on a cushion that he must get to her, and a handkerchief for when he can't.

const ROSE := Color("ee6d8d")
## The eight faces on his sheet, in its order.
const LOOKS := [{"mood": &"proud"}, {"mood": &"teary", "hold": {"inner": -0.3, "up": -0.3, "outer": -0.25}}, {"mood": &"laughing", "hold": {"round_o": 0.25, "wide": -0.3}, "tears": true}, {"mood": &"happy", "hold": {"up": 0.3}},
	{"mood": &"delighted", "hold": {"lid_l": 1.0, "under_l": 0.9}}, {"mood": &"startled", "hold": {"round_o": -1.0, "jaw": -0.49, "press": 0.4, "frown": 0.4}}, {"mood": &"rest", "hold": {"jaw": 0.55, "up": 0.5}}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.24, "up": 0.6}}]

const OWN := {
	&"teary": {"frown": 0.85, "chin": 0.8, "press": 0.15, "inner": 0.90, "outer": -0.40, "up": 0.10, "raise": 0.4, "furrow": 0.5, "lid": 0.44, "under": 0.45, "look": Vector2(0, 0.35)},
}


## Nothing in his hands any more. It's all in the air.
var dropped := false


func _ready() -> void:
	wear("papa")
	finish_bones()
	add_eyes(Vector3(0.06968, 0.974, -0.110), 0.04472)
	face.moods.merge(OWN, true)
	for i in 8:
		flop("plate%d" % i, "plate%d" % i, 0.14, 3.4, 0.26, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	# He talks from under a mustache: longer, lower mouths than hers, and a lower lip that shows.
	face.sounds = {
		"m": {"press": 0.8, "chin": 0.35, "jaw": 0.0}, "f": {"bite": 0.9, "lip_down": 0.2, "jaw": 0.20},
		"e": {"wide": 0.45, "round_o": 0.10, "jaw": 0.50, "lip_down": 0.45}, "a": {"round_o": 0.30, "jaw": 1.05, "lip_down": 0.2},
		"o": {"round_o": 1.0, "jaw": 0.80}, "u": {"pucker": 1.0, "jaw": 0.46}, "s": {"small": 0.7, "jaw": 0.32, "lip_down": 0.45}, " ": {"jaw": 0.05}}
	merge_parts()
	for side: int in [-1, 1]:
		flop("brush%d" % side, "curl%d" % side, 0.06, 2.6, 0.26, 0.03)


## His mustache has feelings too. It perks up with a smile or a fright, droops when he is sad,
## bristles when he is cross, and puffs while he sleeps.
func react(_delta: float) -> void:
	var glad := shows("smile") - 0.55
	var sad := clampf(shows("frown") + 0.4 * shows("chin") - 0.5 * shows("furrow") * maxf(-shows("inner"), 0.0), 0.0, 1.3)
	var cross := clampf(maxf(-shows("inner"), 0.0) * shows("furrow") + 0.3 * shows("scrunch") * (1.0 - shows("jaw")), 0.0, 1.0)
	var fright := clampf(shows("raise") * (1.0 - sad), 0.0, 1.0)
	var lift := 0.16 * glad + 0.14 * fright + 0.10 * cross - 0.30 * sad
	var curl := 0.55 * glad + 0.65 * fright + 0.50 * cross - 0.85 * sad
	var open := clampf(shows("jaw"), 0.0, 1.1)
	var purse := clampf(shows("pucker") + 0.6 * shows("round_o"), 0.0, 1.0)
	# It rides on his upper lip: up and out of the way of an open mouth, gathered in by a round one.
	var up := 0.006 + 0.003 * open + 0.004 * purse - 0.003 * shows("press")
	if face.is_talking():
		lift += 0.13 * open + 0.12 * purse - 0.08 * shows("press")
		curl += 0.10 * open - 0.15 * purse
	elif shows("jaw") > 0.3: # Jiggles along with a laugh.
		curl += 0.16 * sin(clock * 15.0) * shows("smile")
	var puff := 0.10 * sin(clock * 1.7) if face.mood == &"asleep" else 0.0
	for side: int in [-1, 1]:
		var quiver := 0.05 * cross * sin(clock * 41.0 + side)
		turn("brush%d" % side, Vector3(0, -puff * side, (lift + quiver) * side))
		turn("curl%d" % side, Vector3(0, -puff * 1.6 * side, (curl + quiver * 2.0) * side))
		shift("brush%d" % side, Vector3(0, up, -0.25 * up))
		skeleton.set_bone_pose_scale(skeleton.find_bone("brush%d" % side), Vector3(1.0 - 0.10 * purse, 0.86 + 0.30 * cross, 1.0 + 0.28 * cross))


## The cushion and slipper. Hidden when his hands are needed for something else.
func carry(on: bool) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("box"), Vector3.ONE * (1.0 if on else 0.001))


func wave_hanky(on: bool) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("shoe"), Vector3.ONE * (1.0 if on else 0.001))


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
	if posing:
		carry(false)
		wave_hanky(false)
		return
	var rise := 0.0
	face.mood = &"proud"
	carry(mood != Mood.UNMET and mood != Mood.LIMP and not dropped)
	wave_hanky(mood == Mood.UNMET or mood == Mood.MET)
	aim("hips", Vector3.ZERO)
	aim_arm(-1, 0.55, -0.20, 0.80, 0.55)
	match mood:
		Mood.WAITING: # Pats the slipper on its cushion.
			aim_arm(1, 0.66 + sin(clock * 9.0) * 0.08, -0.15, 0.95, 0.40)
			aim("chest", Vector3(-0.12, 0, 0))
			aim("neck", Vector3(-0.05, 0, sin(clock * 1.5) * 0.13))
			aim("head", Vector3(0.24, 0, 0))
		Mood.MET: # Handkerchief aloft, chest out and one foot tapping.
			rise = 0.018 * (1.0 + beat)
			aim("chest", Vector3(0.135 + 0.055 * beat, 0, 0.058))
			aim("neck", Vector3(0.18, -0.17, -0.2))
			aim_arm(1, -0.10, 1.76, -0.04, -1.08 + beat * 0.10)
			aim("shoe", Vector3(0.08, 0.02, -2.82 + beat * 0.4))
			aim("foot1", Vector3(absf(beat) * 0.5, 0, 0))
			face.mood = &"delighted"
		Mood.UNMET: # Dabs his eyes and cranes around the obstruction.
			rise = -0.058
			var side := -1.0 if way.x < 0 else 1.0
			var scan := sin(clock * 3.4)
			aim("chest", Vector3(-0.18, -0.24 * side, -0.42 * side))
			aim("neck", Vector3(0.15, scan * 0.31, -0.42 * side))
			aim("head", Vector3(0.38, -0.31 * way.x, 0.43 * side))
			aim_arm(1, 1.25, -0.10, 1.85, 0.5)
			aim_arm(-1, 1.0, -0.35, 1.0, 0.6)
			face.mood = &"teary"
		Mood.LIMP:
			rise = -0.124
			aim("chest", Vector3(-0.75, 0, 0.24))
			aim("neck", Vector3(-0.92, 0, 0.36))
			aim("head", Vector3(0.32, 0, 0.32))
			for side: int in [-1, 1]:
				aim_arm(side, 0.88, 0.28, 0.0)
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
