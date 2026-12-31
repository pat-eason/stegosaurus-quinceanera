class_name BirthdayGirl
extends Relative
## What Estela's fellow birthday girls share: patchwork cloth, button joints,
## walking wherever they are moved, and a few switches for scenes and photos.

const WOOD := Color("c98a4b")
const FUZZ_SHELLS := 5
const BONE_WHITE := Color("f1e2c3")

var cheering := false
## Something terrible just happened, and she did it.
var sorry := false
## Photos can hold any joint: bone name to turn, added on top of the acting.
var hold := {}
## How she stands in her dress, under all the acting: bone name to turn.
var stance := {}
## Turns the acting off, so only hold and the flop are left.
var posing := false
## Opens the mouth, from 0 to 1, on top of whatever she is doing.
var mouth := 0.0

## Legs that swing when she walks, and which way each goes first.
var gait := {}
var stride := 0.0
var _phase := 0.0
var _speed := 0.0
var _was_at := Vector3.INF
var _hop := 0
var _lift := 0.0
# How far her skirt flares and trails, and how fast that changes.
var _swish := Vector2.ZERO
var _swish_speed := Vector2.ZERO
var _swish_yaw := INF


func finish_bones() -> void:
	super()
	Felt.close_up = true


func merge_parts() -> void:
	super()
	Felt.close_up = false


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
			binds.add_named_bind(bone_name, Transform3D(Basis.IDENTITY, -_rest[String(bone_name)]))
		for i in body.mesh.get_surface_count():
			body.set_surface_override_material(i, _material(source.mesh.surface_get_material(i).resource_name, folder))
		if piece:
			body.name = piece
		skeleton.add_child(body)
		body.skin = binds
		body.skeleton = NodePath("..")
	model.free()
	return body


## A smooth, glossy eye with a smaller pupil than the guests have.
func add_eye(parent: Node3D, at: Vector3, radius: float, turned := Vector3.ZERO) -> GooglyEye:
	var eye := GooglyEye.create(radius)
	eye.pupil = 0.41
	eye.glow = 0.18
	eye.position = at
	eye.rotation = turned
	parent.add_child(eye)
	eyes.append(eye)
	return eye


func _material(kind: String, folder: String) -> Material:
	var mat := ShaderMaterial.new()
	match kind:
		"thread":
			mat.shader = preload("res://shaders/thread.gdshader")
		"satin", "tulle", "gilded":
			mat.shader = load("res://shaders/%s.gdshader" % kind)
			if kind == "satin":
				mat.set_shader_parameter(&"fibers", Felt.fibers())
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
		shell.set_shader_parameter(&"layer", (i + 1.0) / FUZZ_SHELLS)
		under.next_pass = shell
		under = shell


static func cloth(color: Color, dots: Color, dot_size := 0.27, dot_scale := 14.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/patchwork.gdshader")
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"dot_color", dots)
	mat.set_shader_parameter(&"dot_size", dot_size)
	mat.set_shader_parameter(&"dot_scale", dot_scale)
	mat.set_shader_parameter(&"fibers", Felt.fibers())
	return mat


## Sews patches onto a tube's cloth. Each is [Rect2 in UV, print].
static func sew(from: ShaderMaterial, around: float, folds: float, scraps: Array[Color], patches: Array, along := 1.0) -> ShaderMaterial:
	var mat: ShaderMaterial = from.duplicate()
	mat.set_shader_parameter(&"sewn", true)
	mat.set_shader_parameter(&"around", around)
	mat.set_shader_parameter(&"along", along)
	mat.set_shader_parameter(&"folds", folds)
	mat.set_shader_parameter(&"scrap", scraps[0])
	mat.set_shader_parameter(&"scrap_accent", scraps[1])
	mat.set_shader_parameter(&"scrap_accent_2", scraps[2])
	var edges := PackedVector4Array()
	var prints := PackedInt32Array()
	for i in 5:
		var patch: Array = patches[i] if i < patches.size() else [Rect2(), 0]
		var at: Rect2 = patch[0]
		edges.append(Vector4(at.position.x, at.position.y, at.end.x, at.end.y))
		prints.append(patch[1])
	mat.set_shader_parameter(&"patches", edges)
	mat.set_shader_parameter(&"prints", prints)
	return mat


## A feather standing along Y in the XY plane: a bright leaf with a darker spine.
static func feather(parent: Node3D, color: Color, tall: float, at := Vector3.ZERO, turned := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees = turned
	parent.add_child(node)
	Felt.add(node, Felt.leaf(tall * 0.17, tall, 0.012), Felt.material(color, false), Vector3.ZERO, Vector3.ONE, Vector3(0, 90, 0))
	Felt.add(node, Felt.pill(0.0045, tall * 0.82), Felt.material(color.darkened(0.28), false), Vector3(0, tall * 0.42, -0.011), Vector3(1, 1, 1))
	return node


## The joints her photos can turn, with hold.
func joints() -> Array[String]:
	var names: Array[String] = []
	for i in skeleton.get_bone_count():
		names.append(skeleton.get_bone_name(i))
	return names


func _process(delta: float) -> void:
	super(delta)
	if Pace.poses_per_second == Pace.SMOOTH:
		skeleton.top_level = false
		skeleton.transform = Transform3D(Basis.IDENTITY, Vector3.UP * _lift)


func pose(delta: float) -> void:
	clock += delta
	_feel_motion(delta)
	if _was_at == Vector3.INF:
		_was_at = global_position
	var moved := global_position.distance_to(_was_at)
	_was_at = global_position
	if moved > POSE_JUMP:
		moved = 0.0
	_speed = lerpf(_speed, moved / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
	_phase += moved * 8.0
	stride = clampf(_speed, 0.0, 1.0)
	_hop = _hop + 1 if cheering else 0
	_aims.clear()
	_lift = absf(sin(_phase)) * 0.07 * stride
	if not posing:
		act(delta)
	for leg: String in gait:
		aim(leg, _aims.get(leg, Vector3.ZERO) + Vector3(sin(_phase) * 0.55 * stride * gait[leg], 0, 0))
	for bone_name: String in stance:
		aim(bone_name, _aims.get(bone_name, Vector3.ZERO) + stance[bone_name])
	for bone_name: String in hold:
		aim(bone_name, _aims.get(bone_name, Vector3.ZERO) + hold[bone_name])
	var blend := 1.0 - exp(-EAGERNESS * delta)
	for bone_name: String in _aims:
		_poses[bone_name] = _poses.get(bone_name, Vector3.ZERO)
	for bone_name: String in _poses:
		_poses[bone_name] = _poses[bone_name].lerp(_aims.get(bone_name, Vector3.ZERO), blend)
		turn(bone_name, _poses[bone_name])
	swish(delta)
	if Pace.poses_per_second != Pace.SMOOTH: # Stay put between poses while a tween moves on.
		skeleton.top_level = true
		skeleton.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * _lift)


## Swings the skirt: out when she spins, and side to side when she walks.
func swish(delta: float) -> void:
	if skeleton.find_bone("skirt_l") < 0:
		return
	var yaw := global_rotation.y
	if _swish_yaw == INF:
		_swish_yaw = yaw
	var spin := clampf(angle_difference(_swish_yaw, yaw) / maxf(delta, 0.001) / 9.0, -1.0, 1.0)
	_swish_yaw = yaw
	var goal := Vector2(absf(spin), sin(_phase) * stride * 0.35 - spin)
	var steps := ceili(delta / 0.016)
	for i in steps:
		_swish_speed += ((goal - _swish) * 90.0 - _swish_speed * 9.0) * (delta / steps)
		_swish += _swish_speed * (delta / steps)
	var open := _swish.x * 0.30
	var trail := _swish.y * 0.12
	turn("skirt_f", Vector3(open * 0.5, trail, 0))
	turn("skirt_l", Vector3(0, trail, trail * 0.5 - open))
	turn("skirt_r", Vector3(0, trail, trail * 0.5 + open))
	turn("skirt_b", Vector3(-open * 0.6, trail, 0))


## Up in the air and back, six poses to a hop.
func hop(height: float) -> void:
	_lift += [0.0, 0.82, 1.06, 0.98, 0.58, 0.0][_hop % 6 if Pace.poses_per_second else int(clock * 12.0) % 6] * height


## Moves a bone from where it was built.
func shift(bone_name: String, by: Vector3) -> void:
	var id := skeleton.find_bone(bone_name)
	var parent := skeleton.get_bone_parent(id)
	var base: Vector3 = _rest[bone_name] - (_rest[skeleton.get_bone_name(parent)] if parent >= 0 else Vector3.ZERO)
	skeleton.set_bone_pose_position(id, base + by)


func _toes(parent: Node3D, at: Vector3, many: int, spread: float, size: float) -> void:
	for i in many:
		var side := (i - (many - 1) / 2.0) / maxf((many - 1) / 2.0, 1.0)
		Felt.add(parent, Felt.ball(size), Felt.material(BONE_WHITE, false), at + Vector3(side * spread, 0, absf(side) * size * 0.55), Vector3(0.88, 0.85, 1.12))
