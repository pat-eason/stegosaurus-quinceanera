class_name Skirt
extends RefCounted
## Swings a full skirt that hangs on a ring of jointed columns, skirt_a0 and
## skirt_b0 onward. Each column is a weight on two springs, so the gown lags
## behind her, flares when she spins and settles in a swing or two.

const PULL := 62.0 ## Swings back in about 0.8 seconds.
const DRAG := 4.6
const REACH := 0.55 ## How far a hem may stray, as a share of the column.

var _owner: Puppet
var _bones: PackedInt32Array = []
var _middle: PackedVector3Array = [] # Waist to knee, and knee to hem, at rest.
var _tip: PackedVector3Array = []
var _knee_at: PackedVector3Array = []
var _knee_speed: PackedVector3Array = []
var _hem_at: PackedVector3Array = []
var _hem_speed: PackedVector3Array = []


var _bounds: Array[AABB] = []
var _skirt: Mesh


func setup(owner: Puppet, skirt: MeshInstance3D) -> void:
	_owner = owner
	if _skirt == skirt.mesh:
		return
	_skirt = skirt.mesh
	if _bones.is_empty():
		_columns(owner)
	# Measure the hem once per fitting. The net extends well beyond
	# the last spring, and different gowns use the same skeleton.
	_bounds.clear()
	_bounds.resize(_middle.size())
	var column := PackedInt32Array()
	for i in skirt.skin.get_bind_count():
		var name := String(skirt.skin.get_bind_name(i))
		column.append(name.trim_prefix("skirt_b").to_int() if name.begins_with("skirt_b") else -1)
	for surface in _skirt.get_surface_count():
		if _skirt.surface_get_material(surface).resource_name != "net":
			continue
		var arrays := _skirt.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for i in points.size():
			if points[i].y > 0.19:
				continue
			for k in 4:
				var slot := 4 * i + k
				var which := column[joints[slot]]
				if which >= 0 and weights[slot] > 0.03:
					var box := _bounds[which]
					_bounds[which] = AABB(points[i], Vector3.ZERO) if box == AABB() else box.expand(points[i])


func _columns(owner: Puppet) -> void:
	while true:
		var at := _bones.size() / 2
		var upper := owner.skeleton.find_bone("skirt_a%d" % at)
		if upper < 0:
			break
		var lower := owner.skeleton.find_bone("skirt_b%d" % at)
		_bones.append_array([upper, lower])
		var knee := owner.skeleton.get_bone_global_rest(lower).origin - owner.skeleton.get_bone_global_rest(upper).origin
		_middle.append(knee)
		# The hem lies a little further out, just off the floor.
		var below := owner.skeleton.get_bone_global_rest(lower).origin
		var out := Vector3(knee.x, 0, knee.z).normalized() * knee.length() * 0.45
		_tip.append(Vector3(out.x, 0.01 - below.y, out.z))


func act(delta: float) -> void:
	var body := _owner.skeleton
	var place := body.global_transform
	var size := place.basis.get_scale().x
	var many := _middle.size()
	var fresh := _knee_at.size() != many
	if fresh:
		for list: PackedVector3Array in [_knee_at, _knee_speed, _hem_at, _hem_speed]:
			list.resize(many)
	var steps := maxi(1, ceili(delta / 0.012))
	var step := minf(delta / steps, 0.02)
	for i in many:
		var hold := place * body.get_bone_global_pose(body.get_bone_parent(_bones[i * 2])) * Transform3D(Basis.IDENTITY, body.get_bone_rest(_bones[i * 2]).origin)
		var knee_home := hold * _middle[i]
		var hem_home := hold * (_middle[i] + _tip[i])
		if fresh or _knee_at[i].distance_to(knee_home) > 1.5 * size:
			_knee_at[i] = knee_home
			_hem_at[i] = hem_home
			_knee_speed[i] = Vector3.ZERO
			_hem_speed[i] = Vector3.ZERO
		for s in steps:
			_knee_speed[i] += ((knee_home - _knee_at[i]) * PULL * 2.0 - _knee_speed[i] * DRAG * 1.5) * step
			_knee_at[i] += _knee_speed[i] * step
			_hem_speed[i] += ((hem_home - _hem_at[i]) * PULL - _hem_speed[i] * DRAG) * step
			_hem_at[i] += _hem_speed[i] * step
		var far := (_middle[i].length() + _tip[i].length()) * size * REACH
		_knee_at[i] = knee_home + (_knee_at[i] - knee_home).limit_length(far * 0.5)
		_hem_at[i] = hem_home + (_hem_at[i] - hem_home).limit_length(far)
	for i in many:
		var bone := _bones[i * 2]
		var hold := place * body.get_bone_global_pose(body.get_bone_parent(bone)) * Transform3D(Basis.IDENTITY, body.get_bone_rest(bone).origin)
		# Cloth drags its neighbors along.
		var knee := _even(_knee_at, i, hold, _middle)
		var hem := _even(_hem_at, i, hold, _middle, _tip)
		var inward := Vector3(_middle[i].x, 0, _middle[i].z).normalized()
		knee += inward * maxf(0.0, -(knee - _middle[i]).dot(inward)) * 0.8 # Her body is in the way.
		hem += inward * maxf(0.0, -(hem - _middle[i] - _tip[i]).dot(inward)) * 0.6
		hem.y = maxf(hem.y, _middle[i].y + _tip[i].y)
		var upper := Quaternion(_middle[i].normalized(), knee.normalized())
		body.set_bone_pose_rotation(bone, upper)
		var rest := (_tip[i]).normalized()
		var hangs := (upper.inverse() * (hem - upper * _middle[i])).normalized()
		var lower := _bones[i * 2 + 1]
		body.set_bone_pose_rotation(lower, Quaternion(rest, hangs))
		# Let the stiff net compress instead of passing through the stage.
		# Work relative to the soles so a hop still carries the entire gown.
		body.set_bone_pose_position(lower, _middle[i])
		if _bounds[i] != AABB():
			var skin := body.get_bone_global_pose(lower) * body.get_bone_global_rest(lower).affine_inverse()
			var low := (skin * _bounds[i]).position.y
			if low < 0.012:
				var up := body.get_bone_global_pose(bone).basis.inverse() * Vector3.UP
				body.set_bone_pose_position(lower, _middle[i] + up * (0.012 - low))


# Where a weight is, in its column's own space, blended with the columns beside it.
func _even(at: PackedVector3Array, i: int, hold: Transform3D, home: PackedVector3Array, more: PackedVector3Array = []) -> Vector3:
	var rest := home[i] + (more[i] if more else Vector3.ZERO)
	var body := _owner.skeleton
	var moved := Vector3.ZERO
	var weight := 0.0
	for k: int in [-1, 0, 1]:
		var j := i + k
		if j < 0 or j >= at.size():
			continue
		var bone := _bones[j * 2]
		var theirs := body.global_transform * body.get_bone_global_pose(body.get_bone_parent(bone)) * Transform3D(Basis.IDENTITY, body.get_bone_rest(bone).origin)
		var share := 0.5 if k == 0 else 0.25
		moved += (at[j] - theirs * (home[j] + (more[j] if more else Vector3.ZERO))) * share
		weight += share
	return rest + hold.basis.inverse() * (moved / weight)
