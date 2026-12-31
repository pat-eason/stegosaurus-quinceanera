class_name CrowdPuppet
extends Puppet
## A light puppet for the back rows, about a twentieth of a main guest. It is
## built and posed like the others, then recorded by Crowd and never shown.

enum { BODY = 1, SKIN, ACCENT, CLOTH, EYE, PUPIL }
enum Act { CHAT, DANCE, CHEER, DOZE, GASP, FAINT, LAUGH }

const POSES := 24
const OUTFITS := 4
const CREAM := Color("f3e3c4")
## One outline each: the neck from the chest up, how wide, and the head's size.
const SHAPES := [
	{"name": "longneck", "neck": [Vector3(0, 0.66, 0.02), Vector3(0, 0.84, 0.03), Vector3(0, 1.02, -0.02)], "wide": 1.0, "head": 0.105, "snout": 0.09},
	{"name": "horned", "neck": [Vector3(0, 0.62, 0.0), Vector3(0, 0.70, -0.03)], "wide": 1.18, "head": 0.145, "snout": 0.105},
	{"name": "duckbill", "neck": [Vector3(0, 0.66, 0.01), Vector3(0, 0.80, -0.03)], "wide": 0.94, "head": 0.125, "snout": 0.115},
	{"name": "rex", "neck": [Vector3(0, 0.66, 0.0), Vector3(0, 0.77, -0.04)], "wide": 1.05, "head": 0.165, "snout": 0.14},
	{"name": "plated", "neck": [Vector3(0, 0.60, -0.02), Vector3(0, 0.68, -0.07)], "wide": 1.12, "head": 0.12, "snout": 0.10},
	{"name": "raptor", "neck": [Vector3(0, 0.62, 0.01), Vector3(0, 0.76, -0.02)], "wide": 0.80, "head": 0.115, "snout": 0.085},
]
## How high each hop is, one pose at a time.
const HOP := [0.0, 0.82, 1.06, 0.98, 0.58, 0.0]

var shape := 0
## One mesh for each outfit, from the party hat on.
var meshes: Array[ArrayMesh] = []
## Every pose as three texels a bone.
var recording: Image
## Where the patterned scrap is sewn, along the body.
var band := Vector2.ZERO

var _parts := []
var _neck: Array[String] = []
var _heads: Array[Transform3D] = []


static func create(which: int) -> CrowdPuppet:
	var puppet := CrowdPuppet.new()
	puppet.shape = which
	return puppet


func _ready() -> void:
	set_process(false)
	_build()
	for outfit in OUTFITS:
		meshes.append(_write_mesh(outfit + 1))
	_parts.clear()
	_record()


func _build() -> void:
	var look: Dictionary = SHAPES[shape]
	var wide: float = look.wide
	bone("hips", "", Vector3(0, 0.24, 0.0))
	bone("chest", "hips", Vector3(0, 0.44, 0.0))
	var points: Array = look.neck
	for i in points.size() - 1:
		_neck.append("neck%d" % (i + 1))
		bone(_neck[i], "chest" if i == 0 else _neck[i - 1], points[i])
	var at: Vector3 = points[-1]
	bone("head", _neck[-1], at)
	bone("jaw", "head", at + Vector3(0, -0.035, -0.04))
	bone("hat", "head", at + Vector3(0, look.head * 0.85, 0.0))
	var tail := chain("tail", "hips", [Vector3(0, 0.19, 0.12), Vector3(0, 0.13, 0.26), Vector3(0, 0.15, 0.37)])
	for side: int in [-1, 1]:
		var short := 0.55 if look.name == "rex" else 1.0
		chain("arm%d_" % side, "chest", [Vector3(0.135 * side * wide, 0.53, -0.03), Vector3(0.155 * side * wide, 0.53 - 0.13 * short, -0.04)])
	finish_bones()

	var rings := [[at + Vector3(0, 0.01, 0.02), 0.06, 0.06]]
	for i in range(points.size() - 2, -1, -1):
		rings.append([points[i], 0.065, 0.065])
	rings.append_array([[Vector3(0, 0.48, 0.0), 0.135 * wide, 0.12], [Vector3(0, 0.32, 0.01), 0.175 * wide, 0.16],
		[Vector3(0, 0.17, 0.01), 0.165 * wide, 0.155], [Vector3(0, 0.06, 0.01), 0.10 * wide, 0.10]])
	var spine: Array[String] = ["head"]
	for i in range(_neck.size() - 1, -1, -1):
		spine.append(_neck[i])
	spine.append_array(["chest", "hips"])
	var length := at.distance_to(points[0]) + 0.02
	band = Vector2(length + 0.21, length + 0.36)
	_soft(tube(rings, spine, null, 12, 2), BODY)
	_soft(tube([[Vector3(0, 0.2, 0.06), 0.10, 0.10], [Vector3(0, 0.13, 0.26), 0.06, 0.06], [Vector3(0, 0.17, 0.42), 0.012, 0.012]], tail, null, 7, 2), SKIN)
	for side: int in [-1, 1]:
		var arm: Array[String] = ["arm%d_1" % side, "arm%d_2" % side]
		var hand: Vector3 = _rest[arm[1]] + (_rest[arm[1]] - _rest[arm[0]]) * 0.9
		_soft(tube([[_rest[arm[0]], 0.036, 0.036], [_rest[arm[1]], 0.030, 0.030], [hand, 0.032, 0.032]], arm, null, 6, 2), SKIN)
		_add(arm[1], _ball(8), SKIN, hand, Vector3(0.05, 0.05, 0.045))
		_add("hips", _ball(8), SKIN, Vector3(0.09 * side * wide, 0.035, -0.05), Vector3(0.075, 0.045, 0.105))
		flop(arm[0], arm[1], 0.1, 1.6, 0.25, 0.12, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("tail1", "tail3", 0.08, 1.2, 0.2, 0.15)
	flop("hat", "hat", 0.1, 3.0, 0.2, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	_build_head(look, at)
	_build_outfits(look, at)


func _build_head(look: Dictionary, at: Vector3) -> void:
	var size: float = look.head
	var snout: float = look.snout
	_add("head", _ball(12), SKIN, at + Vector3(0, size * 0.35, 0), Vector3(size * 1.02, size * 0.9, size))
	_add("head", _ball(10), SKIN, at + Vector3(0, -0.002, -size * 0.75 - snout * 0.4), Vector3(snout, snout * 0.55, snout * 1.15))
	_add("jaw", _ball(8), 0, at + Vector3(0, -0.03, -size * 0.6 - snout * 0.35), Vector3(snout * 0.86, snout * 0.26, snout * 1.0), Vector3.ZERO, Color("a03a48"))
	_add("jaw", _ball(8), SKIN, at + Vector3(0, -0.047, -size * 0.6 - snout * 0.35), Vector3(snout * 0.9, snout * 0.27, snout * 1.02))
	for side: int in [-1, 1]:
		# Never quite a matching pair.
		var big := size * (0.60 if side > 0 else 0.53)
		var spot := at + Vector3(size * 0.56 * side, size * 0.80, -size * 0.66)
		_add("head", _ball(10), EYE, spot, Vector3(big, big, big * 0.75), Vector3.ZERO, Color("faf7f0"), 0, Vector4(spot.x, spot.y, spot.z, big))
		_add("head", _ball(8), PUPIL, spot + Vector3(0, 0, -big * 0.70), Vector3(big * 0.54, big * 0.54, big * 0.2), Vector3.ZERO, Color("0a0a0c"), 0, Vector4(spot.x, spot.y, spot.z, big))
	match look.name:
		"horned":
			_add("head", Felt.tube(0.24, 0.17, 0.03), ACCENT, at + Vector3(0, size * 0.75, size * 0.55), Vector3.ONE, Vector3(78, 0, 0))
			for side: int in [-1, 1]:
				_add("head", _cone(0.028, 0.14), 0, at + Vector3(size * 0.62 * side, size * 1.45, -size * 0.45), Vector3.ONE, Vector3(-32, 0, -14 * side), CREAM)
			_add("head", _cone(0.024, 0.08), 0, at + Vector3(0, 0.06, -size - snout * 0.75), Vector3.ONE, Vector3(-28, 0, 0), CREAM)
		"duckbill":
			_add("head", _ball(8), ACCENT, at + Vector3(0, size * 1.2, size * 0.95), Vector3(0.04, 0.05, 0.15), Vector3(-32, 0, 0))
			_add("head", _ball(8), ACCENT, at + Vector3(0, -0.006, -size * 0.75 - snout * 1.0), Vector3(snout * 1.12, snout * 0.28, snout * 0.7))
		"rex":
			for side: int in [-1, 1]:
				for i in 2:
					_add("head", _cone(0.013, 0.035), 0, at + Vector3(snout * (0.42 + i * 0.32) * side, -0.052, -size * 0.75 - snout * (1.3 - i * 0.42)), Vector3.ONE, Vector3(180, 0, 0), CREAM)
		"plated":
			for i in 5:
				var up := 1.0 - absf(i - 2) * 0.22
				var bone_name: String = ["neck1", "chest", "chest", "hips", "hips"][i]
				_add(bone_name, Felt.leaf(0.085 * up, 0.19 * up, 0.025), ACCENT,
					[Vector3(0, 0.63, 0.05), Vector3(0, 0.53, 0.10), Vector3(0, 0.41, 0.14), Vector3(0, 0.29, 0.155), Vector3(0, 0.18, 0.19)][i],
					Vector3.ONE, Vector3(42 + i * 12, 0, 0))
		"raptor":
			for i in 3:
				_add("head", _ball(6), ACCENT, at + Vector3(0, size * (1.25 - i * 0.28), size * (0.5 + i * 0.3)), Vector3(0.02, 0.10, 0.036), Vector3(28 + i * 26, 0, 0))
		"longneck":
			for i in 3:
				_add("neck1" if i else "head", _ball(6), ACCENT, at + Vector3(0, -0.10 * i, 0.075 + i * 0.012), Vector3(0.018, 0.045, 0.04))


## Each guest wears one of these.
func _build_outfits(look: Dictionary, at: Vector3) -> void:
	var size: float = look.head
	var top := at + Vector3(0, size * 1.12, 0.0)
	var nose := at + Vector3(0, 0.0, -size * 0.75 - look.snout * 1.35)
	# 1: a party hat, worn crooked.
	_add("hat", _cone(size * 0.62, 0.21), CLOTH, top + Vector3(0.015, 0.085, 0), Vector3.ONE, Vector3(6, 0, -13), Color.WHITE, 1)
	_add("hat", _ball(6), ACCENT, top + Vector3(0.04, 0.19, 0.01), Vector3.ONE * 0.034, Vector3.ZERO, Color.WHITE, 1)
	# 2: an uncle, with a wide straw hat and a big moustache.
	_add("hat", _dome(), 0, top + Vector3(0, size * 0.42, 0.03), Vector3(size * 0.72, 0.13, size * 0.72), Vector3.ZERO, Color("e8c477"), 2)
	_add("hat", _ball(12), 0, top + Vector3(0, size * 0.42, 0.03), Vector3(size * 1.6, 0.022, size * 1.6), Vector3(9, 0, 6), Color("e8c477"), 2)
	_add("hat", Felt.tube(size * 0.74, size * 0.72, 0.03), ACCENT, top + Vector3(0, size * 0.42 + 0.026, 0.03), Vector3.ONE, Vector3.ZERO, Color.WHITE, 2)
	for side: int in [-1, 1]:
		_add("head", _ball(8), 0, nose + Vector3(0.052 * side, -0.004, 0.02), Vector3(0.066, 0.022, 0.024), Vector3(0, 0, 18 * side), Color("3b2320"), 2)
	# 3: an aunt, with a bow and beads.
	for side: int in [-1, 1]:
		_add("hat", _ball(8), ACCENT, top + Vector3(0.062 * side, 0.02, -0.02), Vector3(0.068, 0.05, 0.026), Vector3(0, 0, 24 * side), Color.WHITE, 3)
	_add("hat", _ball(6), CLOTH, top + Vector3(0, 0.015, -0.035), Vector3.ONE * 0.026, Vector3.ZERO, Color.WHITE, 3)
	for i in 7:
		var angle := lerpf(-1.7, 1.7, i / 6.0)
		_add("chest", _ball(6), 0, Vector3(sin(angle) * 0.128 * look.wide, 0.545 - cos(angle) * 0.035, -cos(angle) * 0.128), Vector3.ONE * 0.025, Vector3.ZERO, Color("f3b63f"), 3)
	# 4: a grandmother, with white hair in a bun and flowers.
	_add("hat", _dome(), 0, top + Vector3(0, -size * 0.45, size * 0.12), Vector3(size * 1.12, size * 0.72, size * 1.0), Vector3(10, 0, 0), Color("ece6df"), 4)
	_add("hat", _ball(8), 0, top + Vector3(0, size * 0.36, size * 0.3), Vector3.ONE * size * 0.46, Vector3.ZERO, Color("ece6df"), 4)
	for i in 3:
		_add("hat", _ball(6), [ACCENT, CLOTH, ACCENT][i], top + Vector3((i - 1) * size * 0.55, -0.005 - absf(i - 1) * 0.02, -size * 0.5), Vector3(0.036, 0.036, 0.02), Vector3.ZERO, Color.WHITE, 4)


# --- Making one mesh --------------------------------------------------------

static func _ball(around: int) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = around
	ball.rings = maxi(around / 2 - 1, 2)
	return ball


static func _dome() -> SphereMesh:
	var dome := _ball(10)
	dome.is_hemisphere = true
	dome.height = 1.0
	dome.rings = 3
	return dome


static func _cone(radius: float, tall: float) -> CylinderMesh:
	var cone := Felt.tube(radius, 0.004, tall)
	cone.radial_segments = 9
	cone.cap_top = false
	return cone


func _soft(node: MeshInstance3D, part: int) -> void:
	_parts.append([node.mesh.surface_get_arrays(0), part, Color.WHITE, 0, Vector4.ZERO, -1])
	node.free()


## Places a stiff part in puppet space, on a bone.
func _add(bone_name: String, shape_mesh: Mesh, part: int, at: Vector3, scaled := Vector3.ONE, turned := Vector3.ZERO,
		color := Color.WHITE, outfit := 0, eye := Vector4.ZERO) -> void:
	if shape_mesh is CylinderMesh:
		shape_mesh.radial_segments = mini(shape_mesh.radial_segments, 12)
	var arrays := shape_mesh.surface_get_arrays(0) if shape_mesh is ArrayMesh else (shape_mesh as PrimitiveMesh).get_mesh_arrays()
	var place := Transform3D(Basis.from_euler(turned * (PI / 180.0)) * Basis.from_scale(scaled), at)
	arrays[Mesh.ARRAY_VERTEX] = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	arrays[Mesh.ARRAY_NORMAL] = Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	_parts.append([arrays, part, color, outfit, eye, skeleton.find_bone(bone_name)])


func _write_mesh(outfit: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var eyes_at := PackedFloat32Array()
	var holds := PackedFloat32Array()
	var indices := PackedInt32Array()
	for part: Array in _parts:
		if part[3] != 0 and part[3] != outfit:
			continue
		var arrays: Array = part[0]
		var start := points.size()
		points.append_array(arrays[Mesh.ARRAY_VERTEX])
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs.append_array(arrays[Mesh.ARRAY_TEX_UV])
		uvs.resize(points.size())
		var many := points.size() - start
		for i in many:
			normals.append((arrays[Mesh.ARRAY_NORMAL][i] as Vector3).normalized())
			colors.append(Color(part[2], part[1] / 10.0))
			eyes_at.append_array([part[4].x, part[4].y, part[4].z, part[4].w])
			if part[5] >= 0:
				holds.append_array([part[5], 0, 1.0, 0])
			else:
				holds.append_array(_two_strongest(arrays, i))
		if arrays[Mesh.ARRAY_INDEX] != null:
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				indices.append(start + index)
		else:
			for index in many:
				indices.append(start + index)
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = uvs
	all[Mesh.ARRAY_COLOR] = colors
	all[Mesh.ARRAY_CUSTOM0] = eyes_at
	all[Mesh.ARRAY_CUSTOM1] = holds
	all[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {},
		(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.custom_aabb = AABB(Vector3(-1, -0.1, -1), Vector3(2, 2, 2))
	return mesh


func _two_strongest(arrays: Array, vertex: int) -> Array:
	var best := [0, 0.0]
	var next := [0, 0.0]
	for i in 4:
		var hold := [arrays[Mesh.ARRAY_BONES][vertex * 4 + i], arrays[Mesh.ARRAY_WEIGHTS][vertex * 4 + i]]
		if hold[1] > best[1]:
			next = best
			best = hold
		elif hold[1] > next[1]:
			next = hold
	return [best[0], next[0], best[1] / maxf(best[1] + next[1], 0.0001), 0]


# --- Acting, and recording it -----------------------------------------------

func _record() -> void:
	var many := skeleton.get_bone_count()
	recording = Image.create_empty(many * 3, Act.size() * POSES, false, Image.FORMAT_RGBAH)
	skeleton.skeleton_updated.connect(func() -> void:
		_heads.clear()
		for i in many:
			_heads.append(skeleton.get_bone_global_pose(i) * Transform3D(Basis.IDENTITY, -(_rest[skeleton.get_bone_name(i)] as Vector3))))
	for act: int in Act.values():
		# Loops get a lap to settle. Shocks start from an ordinary chat.
		var once := act == Act.GASP or act == Act.FAINT
		for i in POSES:
			_play(Act.CHAT if once else act, i)
			_settle()
		for i in POSES:
			_play(act, i)
			_settle()
			for b in many:
				var held := _heads[b]
				for r in 3:
					recording.set_pixel(b * 3 + r, act * POSES + i, Color(held.basis.x[r], held.basis.y[r], held.basis.z[r], held.origin[r]))


func _settle() -> void:
	for i in 3:
		skeleton.advance(1.0 / 36.0)
		skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


func _bend_neck(euler: Vector3) -> void:
	for bone_name in _neck:
		turn(bone_name, euler / (_neck.size() + 1.0))
	turn("head", euler / (_neck.size() + 1.0) * (1.6 if _neck.size() < 2 else 1.0))


func _arms(out: float, forward: float, elbow: float, sway := 0.0) -> void:
	for side: int in [-1, 1]:
		turn("arm%d_1" % side, Vector3(forward + sway * side, 0, (out + sway * 0.5) * side))
		turn("arm%d_2" % side, Vector3(elbow, 0, 0))


func _play(act: int, i: int) -> void:
	var beat := TAU * i / POSES
	var lift := 0.0
	var slide := Vector3.ZERO
	var lean := Vector3.ZERO
	turn("chest", Vector3.ZERO)
	match act:
		Act.CHAT:
			lean = Vector3(0, sin(beat) * 0.12, sin(beat) * 0.05)
			_bend_neck(Vector3(-0.08 + 0.10 * sin(beat * 3.0), sin(beat * 2.0) * 0.35, sin(beat) * 0.16))
			_arms(0.25, 0.25, 0.3)
			turn("arm1_1", Vector3(1.2 + 0.45 * sin(beat * 3.0), 0, 0.4))
			turn("arm1_2", Vector3(0.7, 0, 0))
			turn("jaw", Vector3(-0.42 if i % 4 < 2 and i < 16 else -0.05, 0, 0))
		Act.DANCE:
			lean = Vector3(0, sin(beat * 2.0) * 0.4, sin(beat * 2.0) * 0.16)
			slide = Vector3(sin(beat * 2.0) * 0.05, 0, 0)
			lift = absf(sin(beat * 2.0)) * 0.05
			_bend_neck(Vector3(-0.05, 0, -sin(beat * 2.0) * 0.45))
			_arms(0.9, 0.5, 0.9, sin(beat * 2.0) * 0.7)
			turn("jaw", Vector3(-0.3, 0, 0))
		Act.CHEER:
			lift = HOP[i % 6] * 0.15
			var way := 1.0 if i % 12 < 6 else -1.0
			lean = Vector3(0.05, 0, 0.12 * way * HOP[i % 6])
			_bend_neck(Vector3(0.18, 0, 0.2 * way))
			_arms(2.6 - 0.5 * HOP[i % 6], 0.0, 0.0)
			turn("jaw", Vector3(-0.65, 0, 0))
		Act.DOZE:
			var nod := i / 17.0 if i < 18 else 0.0 # Sinks, sinks, wakes up.
			lean = Vector3(-0.10 * nod, 0, 0.12 * nod)
			lift = -0.02 * nod
			_bend_neck(Vector3(-1.25 * nod, 0.1, 0.35 * nod))
			_arms(0.05, 0.0, 0.05)
			turn("jaw", Vector3(-0.25 * nod, 0, 0))
		Act.GASP:
			var back: float = [-0.14, -0.20, 0.42, 0.50, 0.38, 0.30][mini(i, 5)]
			lift = [-0.03, -0.05, 0.15, 0.17, 0.05, 0.0][mini(i, 5)]
			var shiver := 0.05 * (1.0 if i % 2 else -1.0) if i > 5 else 0.0
			lean = Vector3(back * 0.6, 0, shiver * 0.5)
			_bend_neck(Vector3(back * 0.6, shiver, 0))
			_arms(0.2 if i < 2 else 1.75 + shiver, 0.0 if i < 2 else 0.7, 1.2)
			turn("jaw", Vector3(-0.1 if i < 2 else -0.95, 0, 0))
		Act.FAINT:
			var fall: float = [0.0, 0.25, 0.32, 0.30, 0.22, 0.36, 0.72, 1.25, 1.62, 1.42, 1.56, 1.5][mini(i, 11)]
			lean = Vector3(fall, 0, 0.12 * minf(fall, 1.0))
			lift = -0.13 * clampf(fall - 0.4, 0.0, 1.0) + (0.02 * sin(beat * 2.0) if i > 11 else 0.0)
			slide = Vector3(0, 0, 0.1 * clampf(fall - 0.4, 0.0, 1.0))
			_bend_neck(Vector3(0.5 if i > 5 else 0.2, 0, 0.3))
			_arms(1.5 if i > 5 else 1.0, 0.0 if i > 5 else 1.9, 0.6 if i < 6 else 0.0)
			turn("jaw", Vector3(-0.7, 0, 0))
		Act.LAUGH:
			var shake := 1.0 if i % 4 < 2 else 0.0
			lean = Vector3(0.12 - 0.22 * shake, 0, 0.05 * sin(beat))
			lift = 0.03 * shake
			_bend_neck(Vector3(0.35 - 0.5 * shake, 0, 0.15 * sin(beat)))
			_arms(0.1, 0.9, 1.3)
			turn("arm1_1", Vector3(1.65, 0, 0.1))
			turn("arm1_2", Vector3(0.05, 0, 0))
			turn("jaw", Vector3(-0.75 + 0.3 * shake, 0, 0))
	turn("hips", lean)
	skeleton.set_bone_pose_position(0, _rest["hips"] + slide + Vector3.UP * lift)
