class_name Relative
extends Puppet
## The build Estela's grown-up relatives share: a standing rag doll with long
## noodle arms that can act. Each relative adds a head, clothes and moods.

const CREAM := Color("f3e3c4")
## How fast a pose changes. A new mood reads within a third of a second.
const EAGERNESS := 13.0
## How each part follows a pose: swings a second, how soon it settles, and how far it first
## goes the other way. The hips lead and the hands are last, so nothing arrives together.
const FOLLOW := {"hips": [4.2, 0.72, 0.0], "chest": [3.4, 0.58, -0.25], "neck": [2.8, 0.50, -0.35], "head": [2.5, 0.45, -0.45],
	"neck1": [2.9, 0.50, -0.30], "neck2": [2.5, 0.45, -0.35], "tail1": [2.8, 0.50, -0.2], "tail2": [2.4, 0.46, 0.0], "tail3": [2.1, 0.44, 0.0], "tail4": [1.9, 0.42, 0.0],
	"_1": [2.9, 0.50, -0.35], "_2": [2.4, 0.42, -0.2], "_3": [2.0, 0.38, 0.0]}
const FOLLOW_ANY := [3.2, 0.6, 0.0]
const FUZZ_SHELLS := 5
const FAR_SHELLS := 1

## Her wool is painted in loops, so they stand up instead of short hairs.
var looped := false
var clock := 0.0

var _wool: Array[Array] = []
var _woolly := true
var _aims := {}
var _poses := {}
var _rates := {}
var _poses_at := {}
var _goals := {}
## Poses a scene asks for, by bone, in place of what the mood would do. "hips_at" moves the
## hips, and "foot1_at" and "foot-1_at" move the feet while they're off the ground.
var gesture := {}
## The feet and the sway of whoever stands on two of them.
var tread := Gait.new(self)
## How much the arms join in with a walk. Less when they're holding something.
var arm_swing := 0.35
## Somebody else is looking after the feet.
var feet_free := false
## How much the arms, neck and head are thrown about by moving. 0 is a will of iron.
var loose := 1.0
## How hard the legs run when there's no floor.
var pedal := 0.0
## How long this one has been dancing, or less than zero.
var groove := -1.0
var _groove := {}
var _last_basis := Basis.IDENTITY
var _drag := Vector3.ZERO


## Builds the skeleton, body and limbs. Extra bones are [name, parent, place].
func build(skin: Color, belly: Color, extras := []) -> void:
	bone("hips", "", Vector3(0, 0.30, 0.02))
	bone("chest", "hips", Vector3(0, 0.55, 0.03))
	bone("neck", "chest", Vector3(0, 0.74, 0.02))
	bone("head", "neck", Vector3(0, 0.88, -0.04))
	bone("jaw", "head", Vector3(0, 0.84, -0.06))
	var tail := chain("tail", "hips", [Vector3(0, 0.24, 0.18), Vector3(0, 0.15, 0.31), Vector3(0, 0.11, 0.42)])
	var arms := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.17 * side, 0.65, 0.0),
			Vector3(0.20 * side, 0.50, 0.0), Vector3(0.21 * side, 0.36, 0.0)])
		bone("foot%d" % side, "hips", Vector3(0.10 * side, 0.12, -0.02))
	for extra: Array in extras:
		bone(extra[0], extra[1], extra[2])
	finish_bones()

	var felt := Felt.material(skin, false)
	var cream := Felt.material(CREAM, false)
	tube([
		[Vector3(0, 0.89, -0.03), 0.075, 0.075], [Vector3(0, 0.80, 0.015), 0.07, 0.07], [Vector3(0, 0.71, 0.025), 0.095, 0.09],
		[Vector3(0, 0.58, 0.03), 0.165, 0.14], [Vector3(0, 0.42, 0.02), 0.19, 0.17],
		[Vector3(0, 0.27, 0.02), 0.20, 0.18], [Vector3(0, 0.15, 0.02), 0.13, 0.13],
	], ["head", "neck", "chest", "hips"], Felt.scrap_body(skin, belly, Vector2.ZERO, Felt.Pattern.PLAIN, CREAM, CREAM), 20)
	tube([[Vector3(0, 0.26, 0.10), 0.11, 0.11], [Vector3(0, 0.19, 0.25), 0.075, 0.075],
		[Vector3(0, 0.12, 0.38), 0.045, 0.045], [Vector3(0, 0.11, 0.49), 0.008, 0.008]], tail, felt, 12, 3)
	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		noodle(arm, Vector3(0.21 * side, 0.30, 0.0), 0.046, felt)
		var hand := holder(arm[2])
		Felt.add(hand, Felt.ball(0.056), felt, Vector3(0, -0.075, 0), Vector3(1, 0.95, 0.8))
		for finger in 3:
			Felt.add(hand, Felt.ball(0.022), cream, Vector3((finger - 1) * 0.034, -0.118, -0.012))
		Felt.button(holder_at_origin("chest"), Vector3(0.19 * side, 0.665, -0.04), Vector3(-35, 0, -45 * side), 0.042, Color("c98a4b"))
		var foot := holder("foot%d" % side)
		Felt.add(foot, Felt.ball(0.085), felt, Vector3(0, -0.065, -0.05), Vector3(0.95, 0.62, 1.35))
	flop("tail1", "tail3", 0.1, 1.3, 0.22, 0.2)


## A round snout, cheeks, nostrils and a jaw. Returns the head to decorate.
func build_face(skin: Color, belly: Color, eye_size := 0.078) -> BoneAttachment3D:
	var head := holder("head")
	var felt := Felt.material(skin, false)
	var dark := Felt.material(skin.darkened(0.55), false)
	Felt.add(head, Felt.ball(0.135), Felt.material(skin), Vector3(0, 0.05, -0.01), Vector3(1.05, 0.92, 0.98))
	Felt.add(head, Felt.ball(0.105), felt, Vector3(0, 0.0, -0.135), Vector3(1.12, 0.66, 1.05))
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.012), dark, Vector3(0.036 * side, 0.032, -0.235))
		Felt.add(head, Felt.ball(0.034), Felt.material(skin.lerp(Color("f0607c"), 0.55), false), Vector3(0.112 * side, 0.0, -0.10), Vector3(0.45, 1, 1))
		add_eye(head, Vector3(0.074 * side, 0.098, -0.095), eye_size * (1.0 if side > 0 else 0.9), Vector3(0.18, -0.2 * side, 0))
	var jaw := holder("jaw")
	Felt.add(jaw, Felt.ball(0.09), Felt.material(Color("a03a48"), false), Vector3(0, 0.018, -0.09), Vector3(1.08, 0.35, 1.05))
	Felt.add(jaw, Felt.ball(0.092), Felt.material(belly, false), Vector3(0, -0.004, -0.085), Vector3(1.05, 0.42, 1.08))
	return head


## Puts on a sculpted model from models/<who>/, made by art/<who>.py. Its bones
## become this puppet's bones. Add any others first, then call finish_bones().
## With a piece, such as "dress", puts that on over the body and returns it.
func wear(who: String, piece := "") -> MeshInstance3D:
	var folder := "res://models/%s/%s" % [who, who]
	var model: Node = (load(folder + ("_" + piece if piece else "") + ".glb") as PackedScene).instantiate()
	var body: MeshInstance3D
	var from: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in from.get_bone_count():
		var parent := from.get_bone_parent(i)
		if skeleton.find_bone(from.get_bone_name(i)) < 0:
			bone(from.get_bone_name(i), "" if parent < 0 else from.get_bone_name(parent), from.get_bone_global_rest(i).origin)
			skeleton.reset_bone_pose(skeleton.find_bone(from.get_bone_name(i)))
	for source: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		body = MeshInstance3D.new()
		body.mesh = source.mesh
		# Joints are numbered as in the file, so bind them by the file's own names.
		var binds := Skin.new()
		for i in source.skin.get_bind_count():
			var bone_name := source.skin.get_bind_name(i)
			if bone_name == &"":
				bone_name = from.get_bone_name(source.skin.get_bind_bone(i))
			if piece and bone_name == &"leg_fl" and _rest.has("knee_fl"):
				bone_name = &"knee_fl" # Her slipper, from before she had knees.
			binds.add_named_bind(bone_name, Transform3D(Basis.IDENTITY, -_rest[String(bone_name)]))
		for i in body.mesh.get_surface_count():
			body.set_surface_override_material(i, _material(source.mesh.surface_get_material(i).resource_name, folder))
		body.name = piece if piece else String(source.name)
		skeleton.add_child(body)
		body.skin = binds
		body.skeleton = NodePath("..")
	model.free()
	return body


func _material(kind: String, folder: String) -> Material:
	var mat := ShaderMaterial.new()
	match kind:
		"thread":
			mat.shader = preload("res://shaders/thread.gdshader")
		"satin", "tulle", "gilded":
			mat.shader = load("res://shaders/%s.gdshader" % kind)
			if kind == "satin":
				mat.set_shader_parameter(&"fibers", Felt.fibers())
		"net", "gauze", "sheer", "ribbon", "fleece", "sequin":
			mat.shader = load("res://shaders/%s.gdshader" % kind)
			mat.set_shader_parameter(&"fibers", Felt.fibers())
			mat.set_shader_parameter(&"loops", load(folder + "_loops.png"))
		"feathers":
			mat.shader = preload("res://shaders/feather.gdshader")
			mat.set_shader_parameter(&"fibers", Felt.fibers())
		_:
			mat.shader = preload("res://shaders/stuffed.gdshader")
			mat.set_shader_parameter(&"color_map", load(folder + "_color.png"))
			mat.set_shader_parameter(&"normal_map", load(folder + "_normal.png"))
			mat.set_shader_parameter(&"orm_map", load(folder + "_orm.png"))
			_grow_fuzz(mat, folder)
			mat.set_shader_parameter(&"fibers", Felt.fibers())
	return mat


## Loose wool standing off the cloth, drawn as a few thin shells. Phones skip it.
func _grow_fuzz(mat: ShaderMaterial, folder: String) -> void:
	if OS.has_feature("mobile"):
		return
	var under: Material = mat
	for i in FUZZ_SHELLS:
		var shell := ShaderMaterial.new()
		shell.shader = preload("res://shaders/fuzz.gdshader")
		shell.set_shader_parameter(&"color_map", load(folder + "_color.png"))
		shell.set_shader_parameter(&"orm_map", load(folder + "_orm.png"))
		shell.set_shader_parameter(&"loops", 1.0 if looped else 0.0)
		if looped:
			shell.set_shader_parameter(&"long", 0.0078)
		shell.set_shader_parameter(&"layer", (i + 1.0) / FUZZ_SHELLS)
		under.next_pass = shell
		if i == FAR_SHELLS:
			_wool.append([under, shell])
		under = shell


## From across the room nobody sees the last layers of wool, so they aren't drawn.
func _process(delta: float) -> void:
	super(delta)
	var camera := get_viewport().get_camera_3d()
	if _wool.is_empty() or not camera or camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return
	# How much of the picture's height one meter takes up here.
	var big := 0.5 / (maxf(camera.global_position.distance_to(global_position), 0.1) * tan(deg_to_rad(camera.fov) / 2.0))
	var near := big > (0.26 if _woolly else 0.30)
	if near == _woolly:
		return
	_woolly = near
	for pair: Array in _wool:
		pair[0].next_pass = pair[1] if near else null


## A smooth, glossy eye with a smaller pupil than the guests have.
func add_eye(parent: Node3D, at: Vector3, radius: float, turned := Vector3.ZERO, roundness := 0.75, pupil := 0.45) -> GooglyEye:
	var eye := GooglyEye.create(radius)
	eye.pupil = pupil
	eye.glow = 0.18
	eye.deep = roundness
	eye.position = at
	eye.rotation = turned
	parent.add_child(eye)
	eyes.append(eye)
	return eye


## Asks a bone to turn. It gets there quickly but softly.
func aim(bone_name: String, euler: Vector3) -> void:
	_aims[bone_name] = euler


## Raises an arm: forward and out at the shoulder, then the bend of the elbow.
func aim_arm(side: int, forward: float, out: float, bend: float, inward := 0.0) -> void:
	aim("arm%d_1" % side, Vector3(forward, 0, out * side))
	aim("arm%d_2" % side, Vector3(bend, 0, -inward * side))


## Which way the trouble is, in the puppet's own space. Zero when there is none.
func toward_cause() -> Vector3:
	if cause == Vector3.INF:
		return Vector3.ZERO
	var way := to_local(cause)
	way.y = 0.0
	return way.normalized()


## Leans the whole body along a direction. Negative amounts lean away.
func lean(way: Vector3, amount: float) -> Vector3:
	return Vector3(way.z, 0, -way.x) * amount


func pose(delta: float) -> void:
	clock += delta
	_feel_motion(delta)
	_aims.clear()
	_groove = {}
	var breath := sin(clock * 2.1)
	match mood:
		Mood.MET: # Upright, with a proud little bounce.
			aim("hips", Vector3(0, 0, sin(clock * 3.2) * 0.05))
			aim("chest", Vector3(0.12, 0, 0))
			aim("neck", Vector3(0.10, 0, sin(clock * 3.2 + 1.0) * 0.08))
			aim("jaw", Vector3(-0.30, 0, 0))
		Mood.LIMP: # Hung on nothing: everything folds.
			aim("hips", Vector3(-0.12, 0, 0.10))
			aim("chest", Vector3(-0.50, 0, 0.16))
			aim("neck", Vector3(-0.75, 0, 0.35))
			aim("jaw", Vector3(-0.25, 0, 0))
			for side: int in [-1, 1]:
				aim_arm(side, 0.45, 0.05, 0.1)
		_:
			aim("chest", Vector3(breath * 0.03, 0, 0))
			aim("neck", Vector3(-0.08 + breath * 0.04, 0, sin(clock * 0.9) * 0.08))
	act(delta)
	for key: String in gesture:
		if not key.ends_with("_at"):
			_aims[key] = asked(key)
	if groove >= 0.0:
		_dance()
	if not _still():
		tread.act(delta)
		var along := tread.carry(arm_swing)
		along["hips"] = tread.hips_turn
		for bone_name: String in along:
			aim(bone_name, _aims.get(bone_name, Vector3.ZERO) + along[bone_name])
		for side: int in [-1, 1]: # Arms trail when the puppet is flung about, and rise when it drops.
			var arm := "arm%d_1" % side
			aim(arm, _aims.get(arm, Vector3(0, 0, 0.12 * side)) + Vector3(_drag.z, 0, -_drag.x) * 0.9 + Vector3(0, 0, maxf(-_drag.y, 0.0) * 0.8 * side))
		aim("chest", _aims.get("chest", Vector3.ZERO) + Vector3(-_drag.z, 0, _drag.x) * 0.22)
		aim("neck", _aims.get("neck", Vector3.ZERO) + Vector3(-_drag.z, 0, _drag.x) * 0.35)
		aim("head", _aims.get("head", Vector3.ZERO) + Vector3(-_drag.z - _drag.y * 0.5, 0, _drag.x) * 0.25)
	for bone_name: String in _aims:
		_poses[bone_name] = _poses.get(bone_name, Vector3.ZERO)
	for bone_name: String in _poses:
		_poses[bone_name] = _follow(bone_name, _aims.get(bone_name, Vector3.ZERO), _poses[bone_name], delta)
		turn(bone_name, _poses[bone_name])
	if not _still() and not feet_free:
		_stand(delta)
	elif skeleton.find_bone("knee1") >= 0:
		for side: int in [-1, 1]:
			var round_ := clock * 15.0 + PI * 0.5 * side
			turn("leg%d" % side, Vector3(0.35 + sin(round_) * 0.9, 0, 0) * pedal)
			turn("knee%d" % side, Vector3(-0.7 - cos(round_) * 0.6, 0, 0) * pedal)


## Running on nothing: each foot goes round in a circle.
func _pedal(side: int) -> Vector3:
	var round_ := clock * 15.0 + PI * 0.5 * side
	return Vector3(0, 0.05 + 0.045 * sin(round_), 0.10 * cos(round_)) * pedal


func asked(key: String) -> Vector3:
	return gesture.get(key, Vector3.ZERO) * (1.0 if key.begins_with("arm") else Gait.BIG)


## The weight goes from one foot to the other on the beat. The knees give, the free foot
## comes up, the shoulders go against the hips, and the arms and head are late to hear.
func _dance() -> void:
	var beat := groove * 5.6
	var side := sin(beat)
	var give := 0.5 + 0.5 * cos(beat * 2.0) # Lowest in the middle, between feet.
	_groove = {"hips_at": Vector3(0.080 * side, -0.075 * give, 0) * Gait.BIG}
	for foot: int in [-1, 1]:
		var up := maxf(-side * foot, 0.0)
		_groove["foot%d" % foot] = Vector3(0, 0.095 * up * up, -0.03 * up) * Gait.BIG
	var add := {"hips": Vector3(0, 0.24 * side, -0.15 * side), "chest": Vector3(0.05 - 0.14 * give, -0.30 * side, 0.26 * side),
		"neck": Vector3(0.14 * cos(beat * 2.0 - 0.7), 0, 0.17 * sin(beat - 0.8)), "head": Vector3(0, 0, 0.10 * sin(beat - 1.2)), "tail1": Vector3(0, 0.45 * sin(beat - 0.9), 0),
		"arm1_1": Vector3(0.45 * sin(beat * 2.0), 0, 0.40 * sin(beat - 0.5)), "arm-1_1": Vector3(-0.45 * sin(beat * 2.0), 0, 0.40 * sin(beat - 0.5))}
	for key: String in add:
		aim(key, _aims.get(key, Vector3.ZERO) + add[key] * Gait.BIG)


## Held for a photo.
func _still() -> bool:
	return false


## A weight on a spring, pulled toward where the pose wants it.
func _follow(what: String, goal: Vector3, now: Vector3, delta: float) -> Vector3:
	var how: Array = FOLLOW.get(what, FOLLOW.get(what.right(2), FOLLOW_ANY))
	var tight: float = TAU * how[0]
	var before: Vector3 = _goals.get(what, goal)
	var push := ((goal - before) / maxf(delta, 0.001)).limit_length(12.0)
	var rate: Vector3 = _rates.get(what, Vector3.ZERO)
	var steps := ceili(delta / 0.008)
	for i in steps:
		rate += ((goal - now) * tight * tight + push * how[2] * tight - rate * 2.0 * how[1] * tight) * delta / steps
		now += rate * delta / steps
	_goals[what] = goal
	_rates[what] = rate
	return now


## Somebody's arms went right round. Forget the full turns, or they would all be undone.
func unwind() -> void:
	for bone_name: String in _poses:
		for axis in 3:
			var turns := roundf(_poses[bone_name][axis] / TAU) * TAU
			_poses[bone_name][axis] -= turns
			if bone_name in _goals:
				_goals[bone_name][axis] -= turns


## Puts the hips over the feet, and the feet where they belong.
func _stand(delta: float) -> void:
	var hips := skeleton.find_bone("hips")
	_poses_at["hips"] = _follow("hips_at", tread.hips_at + asked("hips_at") + _groove.get("hips_at", Vector3.ZERO) + Vector3(0, clampf(_drag.y, -1.0, 1.0) * -0.03, 0), _poses_at.get("hips", Vector3.ZERO), delta)
	var body := Transform3D(Basis.from_euler(_poses.get("hips", Vector3.ZERO)), _rest.hips + _poses_at.hips)
	skeleton.set_bone_pose_position(hips, body.origin)
	var back := body.affine_inverse()
	for side: int in [-1, 1]:
		var foot := "foot%d" % side
		if skeleton.find_bone(foot) < 0:
			continue
		var place := tread.foot(side)
		if tread.airborne:
			place.origin += Vector3(0, -0.015, 0)
		_poses_at[foot] = _follow("foot_at%d" % side, asked(foot + "_at") + _groove.get(foot, Vector3.ZERO) + _pedal(side), _poses_at.get(foot, Vector3.ZERO), delta)
		place.origin += _poses_at[foot]
		place.basis = place.basis * Basis.from_euler(_poses.get(foot, Vector3.ZERO))
		_bend_leg(side, back * place)


## Bends a leg so its foot gets there. Until there are knees, the foot goes by itself.
func _bend_leg(side: int, to: Transform3D) -> void:
	var foot := skeleton.find_bone("foot%d" % side)
	var knee := skeleton.find_bone("knee%d" % side)
	var thigh := skeleton.find_bone("leg%d" % side)
	if knee < 0 or thigh < 0:
		skeleton.set_bone_pose_position(foot, to.origin)
		skeleton.set_bone_pose_rotation(foot, to.basis.get_rotation_quaternion())
		return
	var top: Vector3 = _rest["leg%d" % side] - _rest.hips
	var bend: Vector3 = _rest["knee%d" % side] - _rest["leg%d" % side]
	var shin: Vector3 = _rest["foot%d" % side] - _rest["knee%d" % side]
	var far := to.origin - top
	var length := clampf(far.length(), absf(bend.length() - shin.length()) + 0.004, bend.length() + shin.length() - 0.002)
	var way := far.normalized()
	var along := (bend.length_squared() - shin.length_squared() + length * length) / (2.0 * length)
	var ahead := to.basis.get_euler().y * Vector3.UP
	ahead = Basis.from_euler(ahead) * Vector3(0.18 * side, 0, -1)
	ahead = (ahead - way * ahead.dot(way)).normalized()
	var joint := way * along + ahead * sqrt(maxf(bend.length_squared() - along * along, 0.0))
	var upper := Quaternion(bend.normalized(), joint.normalized())
	var lower := Quaternion(shin.normalized(), (way * length - joint).normalized())
	skeleton.set_bone_pose_rotation(thigh, upper)
	skeleton.set_bone_pose_rotation(knee, upper.inverse() * lower)
	skeleton.set_bone_pose_rotation(foot, lower.inverse() * to.basis.get_rotation_quaternion())
	# Felt legs stretch a little when the ground is further than they reach.
	skeleton.set_bone_pose_position(foot, shin + lower.inverse() * (far - way * length).limit_length(0.06))


## Each relative's own acting, on top of the shared moods.
func act(_delta: float) -> void:
	pass


## Where the weight up top is pulling.
func _feel_motion(_delta: float) -> void:
	_drag = (tread.lag * -8.0).limit_length(1.6) * loose
