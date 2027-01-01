class_name Primo
extends Kin
## Estela's cousin Chuy, sculpted by art/primo.py after his sheet. Came prepared for the flowers.

const TEAL := Color("50b5a6")
const SKY := Color("62afd1")
const BLUE := Color("2753bc")
## The eight faces on his sheet, in its order.
const LOOKS := [{"mood": &"hopeful_smile"}, {"mood": &"itching"}, {"mood": &"swelling"}, {"mood": &"achoo"}, {"mood": &"embarrassed", "hold": {"press": -0.2}},
	{"mood": &"happy", "hold": {"inner": 0.3}}, {"mood": &"delighted"}, {"mood": &"rest", "hold": {"pucker": 1.0, "jaw": 0.14, "up": 0.5, "smile": -0.4}}]
const OWN := {
	&"hopeful_smile": {"smile": 0.60, "cheek": 0.20, "inner": 0.65, "outer": -0.15, "up": 0.20, "lid": 0.24, "under": 0.16},
	&"itching": {"press": 0.5, "frown_r": 0.5, "smile_l": 0.2, "inner": 0.6, "up_r": 0.5, "lid": 0.16, "scrunch": 0.5, "look": Vector2(0.0, -0.35)},
	&"swelling": {"frown": 0.25, "jaw": 0.42, "lid": 0.70, "under": 1.10, "inner": 1.0, "up": 0.6, "raise": 0.5},
	&"achoo": {"pucker": 0.8, "jaw": 0.16, "lid": 0.74, "under": 1.25, "inner": -1.0, "up": -0.5, "furrow": 1.0, "scrunch": 1.0, "cheek": 0.5},
	&"miserable": {"frown": 0.75, "chin": 0.6, "inner": 0.9, "outer": -0.3, "up": 0.2, "furrow": 0.4, "raise": 0.35, "lid": 0.56, "under": 0.45, "look": Vector2(0.0, -0.2)},
}
const MANGO := Color("ffb941")

var flung := false
var soaked := false
var hanging := false # In mid-air, and just starting to notice.
var sniff := 0.0
var hat_lift := 0.0
var sneeze := 0.0

var _blink_until := 0.0
var _glad := 0.0 # How long he has been happy, for one little hop.
var _floods: Node3D
var _slice: Node3D
var _trail: Node3D
var _fold: Node3D


func _ready() -> void:
	wear("primo")
	finish_bones()
	add_eyes(Vector3(0.05418, 0.979, -0.100), 0.04300)
	face.moods.merge(OWN, true)
	merge_parts()
	var head := holder_at_origin("head")
	var box := holder_at_origin("box")
	_floods = Node3D.new()
	head.add_child(_floods)
	for side: int in [-1, 1]:
		var water := Felt.material(Color("43dfff"), false)
		Felt.add(_floods, Felt.ball(0.034), water, Vector3(side * 0.096, 0.905, -0.135), Vector3(0.7, 1.0, 0.6))
		Felt.add(_floods, Felt.tube(0.031, 0.005, 0.085), water, Vector3(side * 0.090, 0.942, -0.135), Vector3(0.7, 0.8, 0.6))
	_slice = Node3D.new()
	head.add_child(_slice)
	_slice.position = Vector3(0.040, 0.915, -0.285)
	_slice.rotation_degrees = Vector3(90, 25, 0)
	Felt.add(_slice, Felt.tube(0.079, 0.079, 0.024), Felt.material(Color("ff781c"), false))
	Felt.add(_slice, Felt.tube(0.068, 0.068, 0.026), Felt.material(MANGO, false))
	for i in 4:
		Felt.add(_slice, Felt.box(Vector3(0.136, 0.028, 0.005)), Felt.material(CREAM, false), Vector3.ZERO, Vector3.ONE, Vector3(0, i * 45, 0))
	Felt.merge(_slice)
	_fold = _tissue(box, Vector3(-0.085, 0.525, -0.235))
	_trail = Node3D.new()
	box.add_child(_trail)
	for i in 3:
		_tissue(_trail, Vector3(-0.29 - i * 0.14, 0.46 - i * 0.079, 0.08 * i)).rotation.z = i * 1.8


func _tissue(parent: Node3D, at: Vector3) -> Node3D:
	var paper := Node3D.new()
	parent.add_child(paper)
	paper.position = at
	for side: int in [-1, 1]:
		Felt.add(paper, Felt.box(Vector3(0.08, 0.1, 0.012)), Felt.material(Color("fffdf1"), false),
			Vector3(side * 0.02, 0.045, 0), Vector3.ONE, Vector3(12 * side, 25 * side, -28 * side))
	Felt.merge(paper)
	return paper


func act(delta: float) -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("box"), Vector3.ONE * (0.001 if posing else 1.0))
	if posing:
		_floods.visible = false
		_slice.visible = false
		_trail.visible = false
		return
	_glad = _glad + delta if mood == Mood.MET and not flung and not soaked else 0.0
	position.y = 0.12 * sin(PI * minf(_glad / 0.32, 1.0))
	var sick := mood == Mood.UNMET and not soaked and not flung
	var windup := maxf(sneeze, 0.0)
	var size := (2.15 if sick else 1.0) + windup * (0.55 if sick else 1.45)
	size += sniff * 0.26
	var nose := skeleton.find_bone("nose")
	skeleton.set_bone_pose_scale(nose, skeleton.get_bone_pose_scale(nose).lerp(Vector3.ONE * size, 1.0 - exp(-16.0 * delta)))
	_floods.visible = sick
	_slice.visible = soaked
	_trail.visible = flung
	# One sniff pulls the loose tissue clear of its box.
	_fold.position = Vector3(-0.085, 0.525, -0.235).lerp(Vector3(0, 0.80, -0.30), sniff)
	_fold.rotation.z = -0.38 * sniff
	_fold.scale = Vector3.ONE * (1.0 + sniff * 0.44)
	var cap := skeleton.find_bone("cap")
	skeleton.set_bone_pose_position(cap, skeleton.get_bone_rest(cap).origin + Vector3.UP * hat_lift)
	feet_free = flung or soaked
	if feet_free:
		_drag = Vector3.ZERO # Keep the wrists on the rim or the arms spread in flight.
	if flung or soaked or sneeze != 0.0:
		aim("hips", Vector3.ZERO)
		aim("chest", Vector3.ZERO)
	face.mood = &"hopeful_smile"
	face.hold = {}
	aim("cap", Vector3.ZERO)
	for side: int in [-1, 1]:
		var foot := "foot%d" % side
		var offset := Vector3.ZERO
		if flung:
			offset = Vector3(0.11 * side, 0.068, 0)
		elif soaked:
			offset = Vector3(0, 0.12, -0.16)
			aim(foot, Vector3(1.32, 0, side * 0.26))
		if feet_free:
			skeleton.set_bone_pose_position(skeleton.find_bone(foot), _rest[foot] - _rest["hips"] + offset)
	if flung and hanging:
		face.mood = &"startled"
		face.hold = {"lid": 1.3 if clock < _blink_until else 0.0}
		aim("cap", Vector3(-0.1, 0.0, 0.0))
		aim("neck", Vector3.ZERO)
		for side: int in [-1, 1]:
			aim_arm(side, 0.1, 1.55, 0.1)
			aim("foot%d" % side, Vector3(sin(clock * 9.0 + side) * 0.5, 0, side * 0.3))
	elif flung:
		face.mood = &"startled"
		face.hold = {"jaw": 0.5}
		aim("neck", Vector3(0.34, 0.72, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.1, 2.22, 0.1)
			aim("foot%d" % side, Vector3(0.35, 0, side * 0.94))
	elif soaked:
		aim("cap", Vector3(-0.16, 1.2, 0.56))
		aim("neck", Vector3(0.14, sin(clock * 2.0) * 0.3, cos(clock * 2.0) * 0.32))
		face.mood = &"embarrassed"
		face.hold = {"lid": 0.7 if clock < _blink_until else 0.1}
		for side: int in [-1, 1]:
			aim_arm(side, 0.0, 1.9, 0.32, 0.65)
			aim("arm%d_3" % side, Vector3(0.4, 0, -side * 1.2))
	elif sneeze < 0:
		aim("chest", Vector3(-0.52, 0, 0))
		aim("neck", Vector3(-0.66, 1.14, 0))
		face.mood = &"achoo"
		face.hold = {"jaw": 0.5}
		for side: int in [-1, 1]:
			aim_arm(side, -1.8, 0.8, -0.35)
	elif windup > 0:
		aim("neck", Vector3(0.61, 1.21, 0) * windup)
		face.mood = &"swelling" if windup > 0.5 else &"itching"
		face.hold = {"jaw": 0.35 * windup}
		for side: int in [-1, 1]:
			aim_arm(side, 0.6, 0.9 * windup, 0.6)
	elif mood == Mood.WAITING:
		var fold := sin(clock * 4.0)
		_fold.rotation.z = fold * 0.8
		_fold.scale.y = 0.83 - fold * 0.17
		aim("neck", Vector3(0.11, sin(clock * 1.6) * 0.40, 0.1))
		aim_arm(-1, 0.69, -0.14, 0.61, 0.1)
		aim_arm(1, 0.81, -0.52, 0.87 + fold * 0.13, 0.7)
	elif mood == Mood.MET:
		var breath := sin(clock * 2.4)
		face.mood = &"delighted"
		aim("chest", Vector3(0.2 + breath * 0.13, 0, 0))
		aim("neck", Vector3(0.11, 0.42, sin(clock * 6.0) * 0.13))
		for side: int in [-1, 1]:
			aim_arm(side, -0.16, 0.95 + breath * 0.2, 0.24)
	elif sick:
		var way := toward_cause()
		face.mood = &"miserable"
		aim("hips", lean(way, -0.26))
		aim("chest", lean(way, -0.24) + Vector3(0, sin(clock * 32.0) * 0.16, 0))
		aim("neck", Vector3(-0.19, -0.19, 0))
		aim_arm(1, 1.46, -0.085, 0.84, 0.41)
		aim_arm(-1, 0.7, 1.18, 0.44)
	elif mood == Mood.LIMP:
		face.mood = &"asleep"


## One slow blink, for when words fail him.
func blink() -> void:
	_blink_until = clock + 0.35
