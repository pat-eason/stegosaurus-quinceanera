class_name Estela
extends Puppet
## Stand-in Estela: one skinned felt tube on a real skeleton, with loose parts
## hung from bones. Code moves the bones roughly; spring bones add the flop.
## She faces local -Z and is about two tiles long, nose to tail.

## Name, parent and resting place of each bone.
const BONES := [
	["hips", "", Vector3(0, 0.54, 0.15)],
	["chest", "hips", Vector3(0, 0.56, -0.15)],
	["neck1", "chest", Vector3(0, 0.68, -0.36)],
	["neck2", "neck1", Vector3(0, 0.84, -0.47)],
	["head", "neck2", Vector3(0, 0.98, -0.56)],
	["jaw", "head", Vector3(0, 0.94, -0.60)],
	["tail1", "hips", Vector3(0, 0.50, 0.42)],
	["tail2", "tail1", Vector3(0, 0.45, 0.64)],
	["tail3", "tail2", Vector3(0, 0.42, 0.86)],
	["tail4", "tail3", Vector3(0, 0.41, 1.06)],
	["leg_fl", "chest", Vector3(-0.21, 0.42, -0.18)],
	["leg_fr", "chest", Vector3(0.21, 0.42, -0.18)],
	["leg_bl", "hips", Vector3(-0.22, 0.42, 0.24)],
	["leg_br", "hips", Vector3(0.22, 0.42, 0.24)],
]
## Rings of the body tube: position along the spine, then width and height.
const RINGS := [
	[Vector3(0, 0.99, -0.62), 0.10, 0.10], [Vector3(0, 0.90, -0.51), 0.125, 0.125],
	[Vector3(0, 0.77, -0.41), 0.15, 0.17], [Vector3(0, 0.63, -0.28), 0.23, 0.25],
	[Vector3(0, 0.57, -0.10), 0.31, 0.32], [Vector3(0, 0.56, 0.08), 0.33, 0.34],
	[Vector3(0, 0.53, 0.26), 0.29, 0.29], [Vector3(0, 0.49, 0.44), 0.20, 0.20],
	[Vector3(0, 0.45, 0.64), 0.14, 0.14], [Vector3(0, 0.42, 0.86), 0.10, 0.10],
	[Vector3(0, 0.41, 1.06), 0.07, 0.07], [Vector3(0, 0.41, 1.20), 0.02, 0.02],
]
## Where each back plate sits: parent bone, base, height.
const PLATES := [
	["neck1", Vector3(0.03, 0.88, -0.37), 0.20], ["chest", Vector3(-0.04, 0.86, -0.20), 0.30],
	["chest", Vector3(0.04, 0.88, -0.04), 0.40], ["hips", Vector3(-0.04, 0.87, 0.12), 0.42],
	["hips", Vector3(0.04, 0.79, 0.28), 0.33], ["tail1", Vector3(-0.03, 0.66, 0.44), 0.25],
	["tail2", Vector3(0.02, 0.57, 0.62), 0.18],
]
const GREEN := Color("8fa873")
const CREAM := Color("e2d6ad")

var cheering := false
## Extra sideways swing of the tail, used by the twirl.
var tail_swing := 0.0
## She has just done something terrible: head down, jaw open, tail tucked away.
var sorry := false
## Holds the tail dead straight for the moment it hits something.
var striking := false

var _held := Transform3D.IDENTITY
var _lift := Vector3.ZERO
var _lean := Vector3.ZERO
var _phase := 0.0
var _clock := 0.0
var _speed := 0.0
var _last_position := Vector3.INF

# One hop per six exposures. The lean catches up a pose after lift-off.
const HOP := [0.0, 0.82, 1.06, 0.98, 0.58, 0.0]
const SWAY := [0.0, 0.36, 0.94, 1.06, 0.84, 0.18]
var _cheer_pose := 0
# Gasp first. The head dips past its mark, then the tail curls in behind it.
const BOW := [0.46, 1.06, 1.0, 1.0]
const TUCK := [0.18, 0.84, 1.04, 1.0]
const SHIVER := [0.0, 0.025, -0.012, 0.0]
var _sorry_pose := 0


func _ready() -> void:
	for spec: Array in BONES:
		bone(spec[0], spec[1], spec[2])
	for i in PLATES.size():
		bone("plate%d" % i, PLATES[i][0], PLATES[i][1])
	finish_bones()
	_build_body()
	_build_head()
	_build_legs()
	_build_plates()
	_build_tail_spikes()
	_build_springs()
	merge_parts()


## Between poses, stay put even though the tween carries on underneath.
func _process(delta: float) -> void:
	super(delta)
	if Pace.poses_per_second == Pace.SMOOTH:
		skeleton.top_level = false
		skeleton.transform = Transform3D(Basis.from_euler(_lean), _lift)


func pose(delta: float) -> void:
	_clock += delta
	var on_twos := Pace.poses_per_second == Pace.ON_TWOS
	if _last_position == Vector3.INF:
		_last_position = global_position
	var moved := global_position.distance_to(_last_position)
	_last_position = global_position
	if on_twos and moved > POSE_JUMP:
		moved = 0.0
		_speed = 0.0
	_speed = lerpf(_speed, moved / delta, 1.0 - exp(-12.0 * delta))
	_phase += moved * 7.0
	var stride := clampf(_speed, 0.0, 1.0)

	# The puppeteer's hand: a big bob on each step, a slow breath when idle.
	var swing := sin(_phase)
	var cheer := sin(_clock * 6.0) if cheering else 0.0
	var party := absf(cheer) * 0.14
	if on_twos:
		# Snap through the passing pose, linger at full extension.
		swing = clampf(swing * 1.35, -1.0, 1.0)
	if cheering and on_twos:
		var beat := _cheer_pose % HOP.size()
		party = HOP[beat] * 0.14
		cheer = SWAY[beat] * (1.0 if _cheer_pose < HOP.size() else -1.0)
		_cheer_pose = (_cheer_pose + 1) % (2 * HOP.size())
	else:
		_cheer_pose = 0
	var bob := absf(swing) * 0.11 * stride + sin(_clock * 2.2) * 0.012
	_lift = Vector3(0, bob + party, 0)
	_lean = Vector3(0, 0, swing * 0.09 * stride + cheer * 0.12)
	if Pace.poses_per_second != Pace.SMOOTH:
		_held = global_transform
		skeleton.top_level = true
		skeleton.global_transform = _held * Transform3D(Basis.from_euler(_lean), _lift)
	turn("chest", Vector3(sin(_phase * 2.0) * 0.06 * stride, 0, 0))
	turn("leg_fl", Vector3(swing * 0.6 * stride, 0, 0))
	turn("leg_br", Vector3(swing * 0.6 * stride, 0, 0))
	turn("leg_fr", Vector3(-swing * 0.6 * stride, 0, 0))
	turn("leg_bl", Vector3(-swing * 0.6 * stride, 0, 0))
	for i in 4:
		turn("tail%d" % (i + 1), Vector3(0, (0.0 if striking else sin(_clock * 1.7 - i * 0.6) * 0.10) + tail_swing, 0))
	turn("neck1", Vector3(sin(_clock * 1.3) * 0.05, sin(_clock * 0.9) * 0.10, 0))
	var chatter := absf(sin(_clock * 9.0)) * 0.35 if cheering or stride > 0.3 else 0.0
	turn("jaw", Vector3(-0.22 - chatter, 0, 0))
	# Follow the windup tween all the way to a rigid contact pose.
	_spring_limit = 1.0
	if on_twos and striking and not sorry:
		_spring_limit = minf(1.0, absf(tail_swing) * 5.0)
	if _sorry_pose > 0 and (not sorry or not on_twos):
		turn("neck2", Vector3.ZERO)
		_sorry_pose = 0
	if sorry:
		var shiver := sin(_clock * 22.0) * 0.025
		var bow := 1.0
		var tuck := 1.0
		if on_twos:
			# Let the bow settle without a second dip from the neck spring.
			_spring_limit = 0.28
			bow = BOW[_sorry_pose]
			tuck = TUCK[_sorry_pose]
			shiver = SHIVER[_sorry_pose]
			_sorry_pose = mini(_sorry_pose + 1, BOW.size() - 1)
		turn("chest", Vector3(-0.16 * bow, 0, 0))
		turn("neck1", Vector3(-0.42 * bow, shiver, 0))
		turn("neck2", Vector3(0.22, 0, 0.16) * bow)
		turn("jaw", Vector3(-0.9, 0, 0))
		for i in 4: # Hiding the evidence.
			turn("tail%d" % (i + 1), Vector3(0.10, 0.48, 0) * tuck)


func _build_body() -> void:
	var mat := Felt.material(GREEN, true, true)
	mat.set_shader_parameter(&"spots", true)
	tube(RINGS, ["head", "neck2", "neck1", "chest", "hips", "tail1", "tail2", "tail3", "tail4"], mat, 28, 5)


func _build_head() -> void:
	var green := Felt.material(GREEN)
	var cream := Felt.material(CREAM)
	var red := Felt.material(Color("b8433f"), false)
	var pink := Felt.material(Color("ec9aa0"), false)
	var gold := Felt.material(Color("f0b43c"), false)
	var head := holder("head")
	Felt.add(head, Felt.ball(0.17), green, Vector3(0, 0.05, -0.03), Vector3(1.0, 0.9, 1.05))
	Felt.add(head, Felt.ball(0.155), green, Vector3(0, 0.02, -0.20), Vector3(1.05, 0.62, 1.15))
	Felt.add(head, Felt.ball(0.14), red, Vector3(0, -0.02, -0.18), Vector3(1.0, 0.35, 1.1))
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.016), Felt.material(Color("4c5f3f"), false),
			Vector3(0.05 * side, 0.09, -0.34))
		var eye := GooglyEye.create(0.095)
		eye.position = Vector3(0.105 * side, 0.17, -0.10)
		eye.rotation = Vector3(0.15, -0.35 * side, 0)
		head.add_child(eye)
		eyes.append(eye)
	var crown := Node3D.new() # Its own node, so dress-up can swap it.
	crown.name = "Crown"
	head.add_child(crown)
	Felt.add(crown, Felt.tube(0.075, 0.095, 0.07), gold, Vector3(0, 0.24, 0.04))
	for i in 5:
		var angle := TAU * i / 5.0
		Felt.add(crown, Felt.tube(0.03, 0.0, 0.08), gold,
			Vector3(sin(angle) * 0.08, 0.31, 0.04 + cos(angle) * 0.08))
	var jaw := holder("jaw")
	Felt.add(jaw, Felt.ball(0.14), cream, Vector3(0, -0.02, -0.13), Vector3(1.0, 0.42, 1.15))
	Felt.add(jaw, Felt.ball(0.09), pink, Vector3(0, 0.03, -0.15), Vector3(0.9, 0.3, 1.2))


func _build_legs() -> void:
	var green := Felt.material(GREEN.darkened(0.06))
	var cream := Felt.material(CREAM, false)
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var holder := holder(leg)
		Felt.add(holder, Felt.pill(0.115, 0.46), green, Vector3(0, -0.17, 0))
		Felt.add(holder, Felt.ball(0.13), green, Vector3(0, -0.36, -0.02), Vector3(1, 0.5, 1.1))
		for toe in 3:
			Felt.add(holder, Felt.ball(0.035), cream, Vector3((toe - 1) * 0.07, -0.385, -0.135))


func _build_plates() -> void:
	var orange := Felt.material(Color("f0a03c"))
	var coral := Felt.material(Color("e2694f"))
	for i in PLATES.size():
		var tall: float = PLATES[i][2]
		var holder := holder("plate%d" % i)
		Felt.add(holder, Felt.leaf(tall * 0.36, tall, 0.025), coral, Vector3(0, -0.04, 0))
		Felt.add(holder, Felt.leaf(tall * 0.27, tall * 0.78, 0.045), orange, Vector3(0, -0.02, 0))


func _build_tail_spikes() -> void:
	var cream := Felt.material(CREAM)
	var holder := holder("tail4")
	for side: int in [-1, 1]:
		for row in 2:
			Felt.add(holder, Felt.tube(0.04, 0.008, 0.24), cream,
				Vector3(0.07 * side, 0.11, -0.03 + row * 0.11), Vector3.ONE, Vector3(25, 0, -38 * side))


func _build_springs() -> void:
	flop("tail1", "tail4", 0.16, 1.6, 0.25, 0.25, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("neck1", "head", 0.20, 2.2, 0.30, 0.35, SkeletonModifier3D.BONE_DIRECTION_MINUS_Z)
	for i in PLATES.size():
		flop("plate%d" % i, "plate%d" % i, PLATES[i][2], 1.4, 0.18, 0.15,
			SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
