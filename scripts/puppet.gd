class_name Puppet
extends Node3D
## Shared puppet building: a real skeleton, soft felt tubes skinned to it, loose
## parts hung from bones, and spring bones for the flop. Everything faces -Z.

## How a guest feels about where they are, read from the outline of the body.
## Limp before they are placed, upright when happy, leaning or shrunk when not.
enum Mood { WAITING, MET, UNMET, LIMP }

# Beyond half a tile in one exposure the puppet has been repositioned.
const POSE_JUMP := 0.5

var mood := Mood.WAITING
## Where the thing that is wrong stands, in world space. INF when nothing is.
## An unhappy puppet leans toward it or away from it, as suits the character.
var cause := Vector3.INF

var eyes: Array[GooglyEye] = []

var skeleton := Skeleton3D.new()

var _rest := {}
var _springs := SpringBoneSimulator3D.new()
var _previous_pose := Transform3D.IDENTITY
var _stepped := false
var _spring_limit := 1.0
var _unposed := false


func _init() -> void:
	add_child(skeleton)


## Out of sight until the first pose, or they'd stand there like a pattern for an instant.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		skeleton.visible = false
		_unposed = true


func _process(delta: float) -> void:
	if not Pace.ticks(delta) and not _unposed:
		return
	pose(Pace.delta if Pace.delta > 0.0 else maxf(delta, 0.01))
	if _unposed:
		_unposed = false
		skeleton.visible = true
	if Pace.poses_per_second != Pace.SMOOTH:
		_step_springs(Pace.delta)
		return
	if _stepped:
		_springs.influence = 1.0
		_stepped = false
	var steps := ceili(Pace.delta / 0.034)
	for i in steps:
		skeleton.advance(Pace.delta / steps)


## Travel between exposures in private. Only the last pose reaches the screen.
func _step_springs(delta: float) -> void:
	var target := skeleton.global_transform
	var local := skeleton.transform
	var steps := ceili(delta / 0.034)
	if not _stepped or _previous_pose.origin.distance_to(target.origin) > POSE_JUMP:
		_previous_pose = target
		_springs.reset()
		_stepped = true
	# Catch up with a quick turn or a hop, then let the flop return over
	# the next few exposures. A loose head shouldn't cross the whole body.
	var distance := _previous_pose.origin.distance_to(target.origin)
	var facing := _previous_pose.basis.get_rotation_quaternion()
	var turn_angle := facing.angle_to(target.basis.get_rotation_quaternion())
	var catch_up := clampf(maxf(distance * 4.0, turn_angle), 0.0, 0.8)
	_springs.influence = minf(_spring_limit, minf(1.0 - catch_up, _springs.influence + 0.2))
	for i in range(1, steps):
		skeleton.global_transform = _previous_pose.interpolate_with(target, float(i) / steps)
		skeleton.advance(delta / steps)
		# advance() queues an update. Flush it before queuing the next step.
		skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	skeleton.transform = local
	skeleton.advance(delta / steps)
	_previous_pose = target


## Moves the bones. Each puppet has its own.
func pose(_delta: float) -> void:
	pass


func look_at_point(point: Vector3) -> void:
	for eye in eyes:
		eye.target = point


## Adds a bone at a place given in puppet space.
func bone(bone_name: String, parent: String, at: Vector3) -> void:
	var id := skeleton.add_bone(bone_name)
	var origin := at
	if parent != "":
		skeleton.set_bone_parent(id, skeleton.find_bone(parent))
		origin -= _rest[parent]
	_rest[bone_name] = at
	skeleton.set_bone_rest(id, Transform3D(Basis.IDENTITY, origin))


## Adds a chain of bones named prefix1, prefix2… and returns their names.
func chain(prefix: String, parent: String, points: Array[Vector3]) -> Array[String]:
	var names: Array[String] = []
	for i in points.size():
		var bone_name := "%s%d" % [prefix, i + 1]
		bone(bone_name, parent if i == 0 else names[i - 1], points[i])
		names.append(bone_name)
	return names


## Call once, after every bone is added and before anything is hung on them.
func finish_bones() -> void:
	skeleton.reset_bone_poses()
	skeleton.add_child(_springs)
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL


func turn(bone_name: String, euler: Vector3) -> void:
	skeleton.set_bone_pose_rotation(skeleton.find_bone(bone_name), Quaternion.from_euler(euler))


## A node that follows a bone, for hanging rigid parts on.
func holder(bone_name: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	skeleton.add_child(node)
	node.bone_name = bone_name
	return node


func _holder(bone_name: String) -> BoneAttachment3D:
	return holder(bone_name)


## Call last. Joins the parts on every bone into a few skinned meshes, so a
## puppet draws quickly. Body tubes, eyes and the crown stay separate.
func merge_parts() -> void:
	var parts := []
	for child in skeleton.get_children():
		if child is BoneAttachment3D:
			var id := skeleton.find_bone(child.bone_name)
			Felt.gather(child, Transform3D.IDENTITY, parts, id, _rest[child.bone_name], true)
		elif child is MeshInstance3D and child.material_override and not child.material_override.get_shader_parameter(&"body_pattern"):
			parts.append([child, Transform3D.IDENTITY, -1, Vector3.ZERO])
	Felt.join(skeleton, parts, skeleton.create_skin_from_rest_transforms())


## Adds a holder whose children can be placed in puppet space.
func holder_at_origin(bone_name: String) -> Node3D:
	var node := Node3D.new()
	node.position = -_rest[bone_name]
	holder(bone_name).add_child(node)
	return node


## Makes a chain of bones floppy, from its first bone to its last.
func flop(from: String, to: String, tip: float, stiffness: float, drag: float, gravity: float,
		direction := SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT) -> void:
	var i := _springs.setting_count
	_springs.setting_count = i + 1
	_springs.set_root_bone_name(i, from)
	_springs.set_end_bone_name(i, to)
	_springs.set_extend_end_bone(i, true)
	_springs.set_end_bone_direction(i, direction)
	_springs.set_end_bone_length(i, tip)
	_springs.set_stiffness(i, stiffness)
	_springs.set_drag(i, drag)
	_springs.set_gravity(i, gravity)


## A soft tube through rings of [center, half width, half height], skinned to a
## run of bones. UV.x goes around it (0.5 is the underside), UV.y along it.
func tube(rings: Array, spine: Array[String], mat: Material, around := 20, steps := 4) -> MeshInstance3D:
	var count := (rings.size() - 1) * steps + 1
	var centers: Array[Vector3] = []
	var lengths: Array[float] = []
	for r in count:
		var center := _ring_center(rings, float(r) / steps)
		lengths.append(0.0 if r == 0 else lengths[r - 1] + center.distance_to(centers[r - 1]))
		centers.append(center)
	# How far along the tube each bone sits.
	var marks: Array[float] = []
	for bone_name in spine:
		var best := 0
		for r in count:
			if centers[r].distance_squared_to(_rest[bone_name]) < centers[best].distance_squared_to(_rest[bone_name]):
				best = r
		marks.append(lengths[best])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.ZERO
	for r in count:
		var at := float(r) / steps
		var ahead := (_ring_center(rings, at + 0.1) - _ring_center(rings, at - 0.1)).normalized()
		# Carry the frame along the curve, so a tube can bend any way.
		up = ahead.cross(Vector3.RIGHT).normalized() if r == 0 else (up - ahead * up.dot(ahead)).normalized()
		var side := up.cross(ahead)
		var wide := _ring_size(rings, at, 1)
		var tall := _ring_size(rings, at, 2)
		var skin := _weights(spine, marks, lengths[r])
		for a in around + 1:
			var angle := TAU * a / around
			tool.set_uv(Vector2(float(a) / around, lengths[r]))
			tool.set_bones(skin[0])
			tool.set_weights(skin[1])
			tool.set_smooth_group(0)
			tool.add_vertex(centers[r] + side * sin(angle) * wide + up * cos(angle) * tall)
	for r in count - 1:
		for a in around:
			var i := r * (around + 1) + a
			for corner: int in [i, i + 1, i + around + 1, i + 1, i + around + 2, i + around + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	skeleton.add_child(node)
	node.skin = skeleton.create_skin_from_rest_transforms()
	node.skeleton = NodePath("..")
	return node


## A noodle limb: a tube of even width along a chain, gathered at its joints.
func noodle(names: Array[String], tip: Vector3, radius: float, mat: Material) -> void:
	var rings: Array = []
	for i in names.size():
		var here: Vector3 = _rest[names[i]]
		var next: Vector3 = _rest[names[i + 1]] if i + 1 < names.size() else tip
		rings.append([here, radius * 0.86, radius * 0.86])
		rings.append([here.lerp(next, 0.5), radius * 1.12, radius * 1.12])
	rings.append([tip, radius * 0.86, radius * 0.86])
	tube(rings, names, mat, 12, 3)


func add_eye(parent: Node3D, at: Vector3, radius: float, turned := Vector3.ZERO) -> GooglyEye:
	var eye := GooglyEye.create(radius)
	eye.position = at
	eye.rotation = turned
	parent.add_child(eye)
	eyes.append(eye)
	return eye


func _ring_center(rings: Array, at: float) -> Vector3:
	at = clampf(at, 0.0, rings.size() - 1.0)
	var i := mini(int(at), rings.size() - 2)
	var points: Array[Vector3] = []
	for k in [i - 1, i, i + 1, i + 2]:
		points.append(rings[clampi(k, 0, rings.size() - 1)][0])
	return points[1].cubic_interpolate(points[2], points[0], points[3], at - i)


func _ring_size(rings: Array, at: float, field: int) -> float:
	at = clampf(at, 0.0, rings.size() - 1.0)
	var i := mini(int(at), rings.size() - 2)
	var sizes: Array[float] = []
	for k in [i - 1, i, i + 1, i + 2]:
		sizes.append(rings[clampi(k, 0, rings.size() - 1)][field])
	return maxf(cubic_interpolate(sizes[1], sizes[2], sizes[0], sizes[3], at - i), 0.001)


## Blends a point between the two bones on either side of it.
func _weights(spine: Array[String], marks: Array[float], along: float) -> Array:
	if spine.size() == 1:
		return [PackedInt32Array([skeleton.find_bone(spine[0]), 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0])]
	var first := 0
	while first < spine.size() - 2 and along > marks[first + 1]:
		first += 1
	var t := clampf((along - marks[first]) / maxf(marks[first + 1] - marks[first], 0.001), 0.0, 1.0)
	return [
		PackedInt32Array([skeleton.find_bone(spine[first]), skeleton.find_bone(spine[first + 1]), 0, 0]),
		PackedFloat32Array([1.0 - t, t, 0, 0]),
	]
