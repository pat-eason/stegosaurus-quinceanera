class_name Estela
extends Node3D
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

var eyes: Array[GooglyEye] = []
var cheering := false
## Extra sideways swing of the tail, used by the twirl.
var tail_swing := 0.0

var _skeleton: Skeleton3D
var _rest := {}
var _phase := 0.0
var _clock := 0.0
var _speed := 0.0
var _last_position := Vector3.INF


func _ready() -> void:
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	for bone: Array in BONES:
		_add_bone(bone[0], bone[1], bone[2])
	for i in PLATES.size():
		_add_bone("plate%d" % i, PLATES[i][0], PLATES[i][1])
	_skeleton.reset_bone_poses()
	_build_body()
	_build_head()
	_build_legs()
	_build_plates()
	_build_tail_spikes()
	_build_springs()


func look_at_point(point: Vector3) -> void:
	for eye in eyes:
		eye.target = point


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if delta <= 0.0:
		return
	_clock += delta
	if _last_position == Vector3.INF:
		_last_position = global_position
	var moved := global_position.distance_to(_last_position)
	_last_position = global_position
	_speed = lerpf(_speed, moved / delta, 1.0 - exp(-12.0 * delta))
	_phase += moved * 7.0
	var stride := clampf(_speed, 0.0, 1.0)

	# The puppeteer's hand: a big bob on each step, a slow breath when idle.
	var bob := absf(sin(_phase)) * 0.11 * stride + sin(_clock * 2.2) * 0.012
	var party := absf(sin(_clock * 6.0)) * 0.14 if cheering else 0.0
	_skeleton.position.y = bob + party
	_skeleton.rotation.z = sin(_phase) * 0.09 * stride + (sin(_clock * 6.0) * 0.12 if cheering else 0.0)
	_turn("chest", Vector3(sin(_phase * 2.0) * 0.06 * stride, 0, 0))
	_turn("leg_fl", Vector3(sin(_phase) * 0.6 * stride, 0, 0))
	_turn("leg_br", Vector3(sin(_phase) * 0.6 * stride, 0, 0))
	_turn("leg_fr", Vector3(-sin(_phase) * 0.6 * stride, 0, 0))
	_turn("leg_bl", Vector3(-sin(_phase) * 0.6 * stride, 0, 0))
	for i in 4:
		_turn("tail%d" % (i + 1), Vector3(0, sin(_clock * 1.7 - i * 0.6) * 0.10 + tail_swing, 0))
	_turn("neck1", Vector3(sin(_clock * 1.3) * 0.05, sin(_clock * 0.9) * 0.10, 0))
	var chatter := absf(sin(_clock * 9.0)) * 0.35 if cheering or stride > 0.3 else 0.0
	_turn("jaw", Vector3(-0.22 - chatter, 0, 0))


func _add_bone(bone_name: String, parent: String, at: Vector3) -> void:
	var id := _skeleton.add_bone(bone_name)
	var origin := at
	if parent != "":
		_skeleton.set_bone_parent(id, _skeleton.find_bone(parent))
		origin -= _rest[parent]
	_rest[bone_name] = at
	_skeleton.set_bone_rest(id, Transform3D(Basis.IDENTITY, origin))


func _turn(bone_name: String, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_skeleton.find_bone(bone_name), Quaternion.from_euler(euler))


func _holder(bone_name: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	_skeleton.add_child(holder)
	holder.bone_name = bone_name
	return holder


func _build_body() -> void:
	const AROUND := 28
	const STEPS := 5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := (RINGS.size() - 1) * STEPS + 1
	var along := 0.0
	var previous := Vector3(RINGS[0][0])
	for r in count:
		var at := float(r) / STEPS
		var center := Vector3(_ring(at, 0, 0), _ring(at, 0, 1), _ring(at, 0, 2))
		along += center.distance_to(previous)
		previous = center
		var ahead := Vector3(_ring(at + 0.1, 0, 0), _ring(at + 0.1, 0, 1), _ring(at + 0.1, 0, 2))
		var behind := Vector3(_ring(at - 0.1, 0, 0), _ring(at - 0.1, 0, 1), _ring(at - 0.1, 0, 2))
		var up := (ahead - behind).normalized().cross(Vector3.RIGHT).normalized()
		if up.y < 0.0:
			up = -up
		var skin := _weights(center.z)
		for a in AROUND + 1:
			var angle := TAU * a / AROUND
			tool.set_uv(Vector2(float(a) / AROUND, along))
			tool.set_bones(skin[0])
			tool.set_weights(skin[1])
			tool.set_smooth_group(0)
			tool.add_vertex(center + Vector3.RIGHT * sin(angle) * _ring(at, 1)
				+ up * cos(angle) * _ring(at, 2))
	for r in count - 1:
		for a in AROUND:
			var i := r * (AROUND + 1) + a
			for corner: int in [i, i + 1, i + AROUND + 1, i + 1, i + AROUND + 2, i + AROUND + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = tool.commit()
	var mat := Felt.material(GREEN, true, true)
	body.material_override = mat
	_skeleton.add_child(body)
	body.skin = _skeleton.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")


## Reads a ring value at a fractional index, smoothly.
func _ring(at: float, field: int, axis := -1) -> float:
	at = clampf(at, 0.0, RINGS.size() - 1.0)
	var i := mini(int(at), RINGS.size() - 2)
	var values: Array[float] = []
	for k in [i - 1, i, i + 1, i + 2]:
		var ring: Array = RINGS[clampi(k, 0, RINGS.size() - 1)]
		values.append(ring[field][axis] if axis >= 0 else ring[field])
	return cubic_interpolate(values[1], values[2], values[0], values[3], at - i)


## Blends each point between the two nearest spine bones.
func _weights(z: float) -> Array:
	var spine: Array[String] = ["head", "neck2", "neck1", "chest", "hips", "tail1", "tail2", "tail3", "tail4"]
	var first := 0
	while first < spine.size() - 2 and z > _rest[spine[first + 1]].z:
		first += 1
	var a: float = _rest[spine[first]].z
	var b: float = _rest[spine[first + 1]].z
	var t := clampf((z - a) / (b - a), 0.0, 1.0)
	return [
		PackedInt32Array([_skeleton.find_bone(spine[first]), _skeleton.find_bone(spine[first + 1]), 0, 0]),
		PackedFloat32Array([1.0 - t, t, 0, 0]),
	]


func _build_head() -> void:
	var green := Felt.material(GREEN)
	var cream := Felt.material(CREAM)
	var red := Felt.material(Color("b8433f"), false)
	var pink := Felt.material(Color("ec9aa0"), false)
	var gold := Felt.material(Color("f0b43c"), false)
	var head := _holder("head")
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
	Felt.add(head, Felt.tube(0.075, 0.095, 0.07), gold, Vector3(0, 0.24, 0.04))
	for i in 5:
		var angle := TAU * i / 5.0
		Felt.add(head, Felt.tube(0.03, 0.0, 0.08), gold,
			Vector3(sin(angle) * 0.08, 0.31, 0.04 + cos(angle) * 0.08))
	var jaw := _holder("jaw")
	Felt.add(jaw, Felt.ball(0.14), cream, Vector3(0, -0.02, -0.13), Vector3(1.0, 0.42, 1.15))
	Felt.add(jaw, Felt.ball(0.09), pink, Vector3(0, 0.03, -0.15), Vector3(0.9, 0.3, 1.2))


func _build_legs() -> void:
	var green := Felt.material(GREEN.darkened(0.06))
	var cream := Felt.material(CREAM, false)
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var holder := _holder(leg)
		Felt.add(holder, Felt.pill(0.115, 0.46), green, Vector3(0, -0.17, 0))
		Felt.add(holder, Felt.ball(0.13), green, Vector3(0, -0.36, -0.02), Vector3(1, 0.5, 1.1))
		for toe in 3:
			Felt.add(holder, Felt.ball(0.035), cream, Vector3((toe - 1) * 0.07, -0.385, -0.135))


func _build_plates() -> void:
	var orange := Felt.material(Color("f0a03c"))
	var coral := Felt.material(Color("e2694f"))
	for i in PLATES.size():
		var tall: float = PLATES[i][2]
		var holder := _holder("plate%d" % i)
		Felt.add(holder, _leaf(tall * 0.36, tall, 0.025), coral, Vector3(0, -0.04, 0))
		Felt.add(holder, _leaf(tall * 0.27, tall * 0.78, 0.045), orange, Vector3(0, -0.02, 0))


func _build_tail_spikes() -> void:
	var cream := Felt.material(CREAM)
	var holder := _holder("tail4")
	for side: int in [-1, 1]:
		for row in 2:
			Felt.add(holder, Felt.tube(0.04, 0.008, 0.24), cream,
				Vector3(0.07 * side, 0.11, -0.03 + row * 0.11), Vector3.ONE, Vector3(25, 0, -38 * side))


## A flat, pointed felt leaf in the YZ plane, slightly puffed in the middle.
func _leaf(half_width: float, tall: float, puff: float) -> ArrayMesh:
	var outline: Array[Vector3] = []
	const POINTS := 20
	for i in POINTS:
		var t := float(i) / POINTS
		var up := 0.5 - 0.5 * cos(TAU * t)
		var wide := pow(sin(PI * clampf(up * 0.88 + 0.12, 0.0, 1.0)), 0.8) * half_width
		outline.append(Vector3(0, up * tall, wide * signf(sin(TAU * t))))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		var middle := Vector3(puff * side, tall * 0.42, 0)
		for i in POINTS:
			var a := outline[i]
			var b := outline[(i + 1) % POINTS]
			for point: Vector3 in ([middle, a, b] if side > 0 else [middle, b, a]):
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


func _build_springs() -> void:
	var springs := SpringBoneSimulator3D.new()
	_skeleton.add_child(springs)
	springs.setting_count = 2 + PLATES.size()
	_spring(springs, 0, "tail1", "tail4", SkeletonModifier3D.BONE_DIRECTION_PLUS_Z, 0.16, 1.6, 0.25, 0.25)
	_spring(springs, 1, "neck1", "head", SkeletonModifier3D.BONE_DIRECTION_MINUS_Z, 0.20, 2.2, 0.30, 0.35)
	for i in PLATES.size():
		_spring(springs, 2 + i, "plate%d" % i, "plate%d" % i,
			SkeletonModifier3D.BONE_DIRECTION_PLUS_Y, PLATES[i][2], 1.4, 0.18, 0.15)


func _spring(springs: SpringBoneSimulator3D, i: int, from: String, to: String,
		direction: SkeletonModifier3D.BoneDirection, length: float,
		stiffness: float, drag: float, gravity: float) -> void:
	springs.set_root_bone_name(i, from)
	springs.set_end_bone_name(i, to)
	springs.set_extend_end_bone(i, true)
	springs.set_end_bone_direction(i, direction)
	springs.set_end_bone_length(i, length)
	springs.set_stiffness(i, stiffness)
	springs.set_drag(i, drag)
	springs.set_gravity(i, gravity)
