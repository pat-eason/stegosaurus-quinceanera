class_name Primo
extends Relative
## Estela's cousin. Came prepared for the flowers.

const TEAL := Color("50b5a6")
const SKY := Color("62afd1")
const BLUE := Color("2753bc")
const MANGO := Color("ffb941")

var flung := false
var soaked := false
var hanging := false # In mid-air, and just starting to notice.
var sniff := 0.0
var hat_lift := 0.0
var sneeze := 0.0

var _blink_until := 0.0
var _glad := 0.0 # How long he has been happy, for one little hop.
var _nose: MeshInstance3D
var _tears: Node3D
var _slice: Node3D
var _trail: Node3D
var _fold: Node3D


func _ready() -> void:
	build(TEAL, CREAM, [["cap", "head", Vector3(0, 1.035, -0.04)]])
	_shirt()
	var head := build_face(SKY, CREAM, 0.071)
	# Dark felt at the hinge shows when his jaw drops.
	Felt.add(holder("jaw"), Felt.ball(0.065), Felt.material(Color("712339"), false),
		Vector3(0, 0.026, -0.052), Vector3(1.21, 0.76, 1.12))
	for eye in eyes:
		eye.add_lid(Felt.material(SKY, false), 0.0)
	# The crest curls out of the back of his baseball cap.
	Felt.add(head, Felt.pill(0.064, 0.36), Felt.material(SKY), Vector3(0.092, 0.11, 0.18), Vector3.ONE, Vector3(101, 32, 0))
	var cap := holder("cap")
	var blue := Felt.material(BLUE, false)
	Felt.add(cap, Felt.ball(0.158), blue, Vector3(0, 0.01, 0.012), Vector3(1, 0.46, 0.96))
	Felt.add(cap, Felt.ball(0.15), blue, Vector3(0, 0, -0.14), Vector3(1.05, 0.115, 0.92), Vector3(9, 0, 0))
	Felt.add(cap, Felt.ball(0.022), Felt.material(MANGO, false), Vector3(0, 0.078, 0.01))
	var box := holder_at_origin("chest")
	Felt.add(box, Felt.box(Vector3(0.215, 0.12, 0.12)), Felt.patterned(Felt.Pattern.DOTS, BLUE, SKY, 22.0), Vector3(-0.07, 0.456, -0.21))
	Felt.add(box, Felt.box(Vector3(0.225, 0.022, 0.13)), blue, Vector3(-0.07, 0.52, -0.21))
	merge_parts()

	_nose = Felt.add(head, Felt.ball(0.069), Felt.material(Color("f13043")), Vector3(0, 0.0, -0.25))
	_tears = Node3D.new()
	head.add_child(_tears)
	for side: int in [-1, 1]:
		var water := Felt.material(Color("43dfff"), false)
		Felt.add(_tears, Felt.ball(0.034), water, Vector3(side * 0.149, -0.026, -0.157), Vector3(1, 1.3, 1))
		Felt.add(_tears, Felt.tube(0.031, 0.005, 0.085), water, Vector3(side * 0.143, 0.022, -0.157))
	_slice = Node3D.new()
	head.add_child(_slice)
	_slice.position = Vector3(0.057, -0.035, -0.316)
	_slice.rotation_degrees = Vector3(90, 25, 0)
	Felt.add(_slice, Felt.tube(0.079, 0.079, 0.024), Felt.material(Color("ff781c"), false))
	Felt.add(_slice, Felt.tube(0.068, 0.068, 0.026), Felt.material(MANGO, false))
	for i in 4:
		Felt.add(_slice, Felt.box(Vector3(0.136, 0.028, 0.005)), Felt.material(CREAM, false), Vector3.ZERO, Vector3.ONE, Vector3(0, i * 45, 0))
	Felt.merge(_slice)
	_fold = _tissue(box, Vector3(-0.07, 0.53, -0.21))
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


func _shirt() -> void:
	var shorts := holder_at_origin("hips")
	Felt.add(shorts, Felt.lathe([Vector2(0.176, 0.396), Vector2(0.201, 0.34), Vector2(0.209, 0.265), Vector2(0.18, 0.163), Vector2(0.13, 0.135), Vector2(0.0, 0.133)], 0, 0, 24),
		Felt.material(Color("36568a"), false), Vector3(0, 0, 0.02), Vector3(1, 1, 0.94))
	var shirt := holder_at_origin("chest")
	var print_mat := Felt.patterned(Felt.Pattern.FLORAL, MANGO, Color("e45348"), 9.0)
	var trim := Felt.material(Color("ff754a"), false)
	Felt.add(shirt, Felt.lathe([Vector2(0.102, 0.719), Vector2(0.193, 0.64), Vector2(0.21, 0.48), Vector2(0.231, 0.25), Vector2(0.192, 0.248)], 5, 0.008, 30),
		print_mat, Vector3(0, 0, 0.024), Vector3(1, 1, 0.91))
	for side: int in [-1, 1]:
		var sleeve := holder("arm%d_1" % side)
		Felt.add(sleeve, Felt.lathe([Vector2(0.002, 0.075), Vector2(0.059, 0.051), Vector2(0.077, 0.016), Vector2(0.09, -0.139), Vector2(0.04, -0.136)], 0, 0, 16),
			print_mat, Vector3(0.014 * side, 0, 0), Vector3.ONE, Vector3(0, 0, side * 10))
		Felt.add(shirt, Felt.leaf(0.058, 0.154, 0.018), trim, Vector3(side * 0.121, 0.57, -0.142)).basis = Basis(Vector3.BACK, side * 0.49) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, PI / 2)
		Felt.add(holder("foot%d" % side), Felt.pill(0.054, 0.225), Felt.material(TEAL, false), Vector3(0, 0.057, 0))
	Felt.button(shirt, Vector3(0, 0.355, -0.182), Vector3(-85, 0, 0), 0.023, CREAM)


func act(delta: float) -> void:
	_glad = _glad + delta if mood == Mood.MET and not flung and not soaked else 0.0
	position.y = 0.12 * sin(PI * minf(_glad / 0.32, 1.0))
	var sick := mood == Mood.UNMET and not soaked and not flung
	var windup := maxf(sneeze, 0.0)
	var size := (2.15 if sick else 1.0) + windup * (0.55 if sick else 1.45)
	size += sniff * 0.26
	_nose.scale = _nose.scale.lerp(Vector3.ONE * size, 1.0 - exp(-16.0 * delta))
	_tears.visible = sick
	_slice.visible = soaked
	_trail.visible = flung
	# One sniff pulls the loose tissue clear of its box.
	_fold.position = Vector3(-0.07, 0.53, -0.21).lerp(Vector3(0, 0.665, -0.407), sniff)
	_fold.rotation.z = -0.38 * sniff
	_fold.scale = Vector3.ONE * (1.0 + sniff * 0.44)
	var cap := skeleton.find_bone("cap")
	skeleton.set_bone_pose_position(cap, skeleton.get_bone_rest(cap).origin + Vector3.UP * hat_lift)
	if flung or soaked:
		_drag = Vector3.ZERO # Keep the wrists on the rim or the arms spread in flight.
	if flung or soaked or sneeze != 0.0:
		aim("hips", Vector3.ZERO)
		aim("chest", Vector3.ZERO)
	var lids := 0.0
	aim("cap", Vector3(0.08, -1.08, 0.06))
	for side: int in [-1, 1]:
		var foot := "foot%d" % side
		var offset := Vector3.ZERO
		if flung:
			offset = Vector3(0.11 * side, 0.068, 0)
		elif soaked:
			offset = Vector3(0, 0.12, -0.16)
			aim(foot, Vector3(1.32, 0, side * 0.26))
		skeleton.set_bone_pose_position(skeleton.find_bone(foot), _rest[foot] - _rest["hips"] + offset)
	if flung and hanging:
		lids = 1.0 if clock < _blink_until else 0.0
		aim("cap", Vector3(-0.1, 0.0, 0.0))
		aim("jaw", Vector3(-0.12, 0, 0))
		aim("neck", Vector3.ZERO)
		for side: int in [-1, 1]:
			aim_arm(side, 0.1, 1.55, 0.1)
			aim("foot%d" % side, Vector3(sin(clock * 9.0 + side) * 0.5, 0, side * 0.3))
	elif flung:
		aim("jaw", Vector3(-1.03, 0, 0))
		aim("neck", Vector3(0.34, 0.72, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.1, 2.22, 0.1)
			aim("foot%d" % side, Vector3(0.35, 0, side * 0.94))
	elif soaked:
		aim("cap", Vector3(-0.16, 1.2, 0.56))
		aim("neck", Vector3(0.14, sin(clock * 2.0) * 0.3, cos(clock * 2.0) * 0.32))
		aim("jaw", Vector3(-0.42, 0, 0))
		lids = 1.0 if clock < _blink_until else 0.43
		for side: int in [-1, 1]:
			aim_arm(side, 0.0, 1.9, 0.32, 0.65)
			aim("arm%d_3" % side, Vector3(0.4, 0, -side * 1.2))
	elif sneeze < 0:
		aim("chest", Vector3(-0.52, 0, 0))
		aim("neck", Vector3(-0.66, 1.14, 0))
		aim("jaw", Vector3(-1.1, 0, 0))
		lids = 1.0
		for side: int in [-1, 1]:
			aim_arm(side, -1.8, 0.8, -0.35)
	elif windup > 0:
		aim("neck", Vector3(0.61, 1.21, 0) * windup)
		aim("jaw", Vector3(-0.95 * windup, 0, 0))
		lids = windup
		for side: int in [-1, 1]:
			aim_arm(side, 0.6, 0.9 * windup, 0.6)
	elif mood == Mood.WAITING:
		var fold := sin(clock * 4.0)
		_fold.rotation.z = fold * 0.8
		_fold.scale.y = 0.83 - fold * 0.17
		aim("neck", Vector3(0.11, sin(clock * 1.6) * 0.59, 0.1))
		aim_arm(-1, 0.69, -0.14, 0.61, 0.1)
		aim_arm(1, 0.81, -0.52, 0.87 + fold * 0.13, 0.7)
	elif mood == Mood.MET:
		var breath := sin(clock * 2.4)
		aim("chest", Vector3(0.2 + breath * 0.13, 0, 0))
		aim("neck", Vector3(0.11, 0.42, sin(clock * 6.0) * 0.13))
		for side: int in [-1, 1]:
			aim_arm(side, -0.16, 0.95 + breath * 0.2, 0.24)
	elif sick:
		var way := toward_cause()
		lids = 0.55
		aim("hips", lean(way, -0.26))
		aim("chest", lean(way, -0.24) + Vector3(0, sin(clock * 32.0) * 0.16, 0))
		aim("neck", Vector3(-0.19, -0.19, 0))
		aim_arm(1, 1.46, -0.085, 0.84, 0.41)
		aim_arm(-1, 0.7, 1.18, 0.44)
	for eye in eyes:
		eye.droop = lids


## One slow blink, for when words fail him.
func blink() -> void:
	_blink_until = clock + 0.35
