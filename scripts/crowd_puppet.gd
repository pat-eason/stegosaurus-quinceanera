class_name CrowdPuppet
extends Puppet
## A light puppet for the back rows, about a twentieth of a main guest. It is
## built and posed like the others, then recorded by Crowd and never shown.

enum { BODY = 1, SKIN, ACCENT, CLOTH, EYE, PUPIL, MUZZLE, BUTTON, FRILL, SHOE, CONE, LID, NAIL, SLEEVE }
enum Act { CHAT, DANCE, CHEER, DOZE, GASP, FAINT, LAUGH, SULK, FOLD, WHISPER }

const POSES := 24
const OUTFITS := 4
const CREAM := Color("f3e3c4")
## One outline each: the neck from the chest up, how wide, and the head's size.
const SHAPES := [ # The same numbers as in art/crowd.py, which sculpts them.
	{"name": "longneck", "neck": [Vector3(0, 0.66, 0.02), Vector3(0, 0.84, 0.03), Vector3(0, 1.02, -0.02)], "wide": 1.0, "head": 0.128, "snout": Vector3(0, -0.10, -0.80), "nose": Vector3(0.66, 0.46, 0.66)},
	{"name": "horned", "neck": [Vector3(0, 0.62, 0.0), Vector3(0, 0.70, -0.03)], "wide": 1.14, "head": 0.172, "snout": Vector3(0, -0.12, -0.78), "nose": Vector3(0.66, 0.46, 0.58)},
	{"name": "duckbill", "neck": [Vector3(0, 0.66, 0.01), Vector3(0, 0.80, -0.03)], "wide": 0.97, "head": 0.146, "snout": Vector3(0, -0.14, -0.86), "nose": Vector3(0.84, 0.36, 0.68)},
	{"name": "rex", "neck": [Vector3(0, 0.66, 0.0), Vector3(0, 0.77, -0.04)], "wide": 1.06, "head": 0.182, "snout": Vector3(0, -0.10, -0.84), "nose": Vector3(0.74, 0.52, 0.68)},
	{"name": "plated", "neck": [Vector3(0, 0.60, -0.02), Vector3(0, 0.68, -0.07)], "wide": 1.14, "head": 0.158, "snout": Vector3(0, -0.10, -0.80), "nose": Vector3(0.64, 0.46, 0.62)},
	{"name": "raptor", "neck": [Vector3(0, 0.62, 0.01), Vector3(0, 0.76, -0.02)], "wide": 0.88, "head": 0.144, "snout": Vector3(0, -0.10, -0.88), "nose": Vector3(0.52, 0.42, 0.76)},
]
## How high each hop is, one pose at a time.
const HOP := [0.0, 0.82, 1.06, 0.98, 0.58, 0.0]

var shape := 0
## One mesh for each outfit, starting with the kids.
var meshes: Array[ArrayMesh] = []
## Every pose as three texels a bone.
var recording: Image

static var _shelf: Dictionary = {} # Sculpted pieces, by name.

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
	bone("jaw", "head", at + Vector3(0, look.snout.y - 0.02, -0.42) * look.head)
	bone("hat", "head", at + Vector3(0, look.head * 1.1, 0.0))
	var tail := chain("tail", "hips", [Vector3(0, 0.19, 0.12), Vector3(0, 0.13, 0.26), Vector3(0, 0.15, 0.37)])
	for side: int in [-1, 1]:
		var short := 0.66 if look.name == "rex" else 1.0
		chain("arm%d_" % side, "chest", [Vector3(0.158 * side * wide, 0.525, -0.02), Vector3(0.226 * side * wide, 0.525 - 0.118 * short, -0.045)])
		bone("foot%d" % side, "hips", Vector3(0.10 * side * wide, 0.05, -0.03))
	finish_bones()

	_open_shelf()
	# Shirt and shorts, waistcoat, party dress, and a shawl over a long skirt.
	for outfit in OUTFITS:
		_sculpt("body%d" % outfit, BODY, ["hips", "chest"] + _neck + ["head"], outfit + 1)
	_sculpt("tail", SKIN, tail)
	for side: int in [-1, 1]:
		var arm: Array[String] = ["arm%d_1" % side, "arm%d_2" % side]
		_sculpt("arm", SKIN, arm, 0, side)
		for outfit in [1, 3, 4]:
			_sculpt("sleeve", SLEEVE, [arm[0]], outfit, side)
		_sculpt("foot", SHOE, ["foot%d" % side], 0, side)
		_sculpt("nails", NAIL, ["foot%d" % side], 0, side)
		_add(arm[0], _ball(6), BUTTON, Vector3(0.172 * side * wide, 0.535, -0.088),
			Vector3(0.030, 0.030, 0.016), Vector3(12, -24 * side, 0), Color("ebac48"))
		flop(arm[0], arm[1], 0.1, 1.6, 0.25, 0.12, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("tail1", "tail3", 0.08, 1.2, 0.2, 0.15)
	flop("hat", "hat", 0.1, 3.0, 0.2, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)

	_build_head(look, at)
	_build_outfits(look, at)


func _build_head(look: Dictionary, at: Vector3) -> void:
	var size: float = look.head
	var snout: Vector3 = look.snout
	var nose: Vector3 = look.nose
	_sculpt("head", SKIN, ["head"])
	_sculpt("jaw", SKIN, ["jaw"])
	# The dark inside of the mouth, and a tongue that rides on the jaw.
	_add("head", _ball(8), 0, at + (snout + Vector3(0, -0.16, 0.16)) * size, nose * Vector3(0.80, 0.34, 0.86) * size, Vector3.ZERO, Color("5a1f2a"))
	_add("jaw", _ball(6), 0, at + (snout + Vector3(0, -0.19, 0.02)) * size, nose * Vector3(0.46, 0.14, 0.58) * size, Vector3.ZERO, Color("dc7480"))
	for side: int in [-1, 1]:
		# Never quite a matching pair.
		var big := size * (0.405 if side > 0 else 0.380)
		var spot := at + Vector3(0.43 * side, 0.47, -0.90) * size
		var eye := Vector4(spot.x, spot.y, spot.z, big)
		_add("head", _ball(12), EYE, spot, Vector3.ONE * big, Vector3.ZERO, Color("faf7f0"), 0, eye)
		_add("head", _ball(10), PUPIL, spot + Vector3(0, 0, -big * 0.84), Vector3(big * 0.48, big * 0.48, big * 0.20), Vector3.ZERO, Color("291b19"), 0, eye)
		_sculpt("lid", LID, ["head"], 0, side, eye)
		var brow := spot + Vector3(0.02 * side, 0.50, -0.12) * size
		for outfit in range(1, 5):
			_add("head", _ball(8), 0, brow, Vector3([0.25, 0.31, 0.26, 0.26][outfit - 1], [0.062, 0.098, 0.060, 0.078][outfit - 1], 0.11) * size,
				Vector3(-18, -14 * side, [-9, 12, -12, -12][outfit - 1] * side), Color(["4a2b22", "3a2019", "4c2338", "e6ddd2"][outfit - 1]), outfit, Vector4(0, brow.y, 0, -5))
		for i in 2:
			_add("head", _cone(0.011, size * 0.22), 0, spot + Vector3(0.30 * side + 0.05 * side * i, 0.17 - 0.13 * i, -0.17) * size, Vector3.ONE,
				Vector3(-50, 0, (-62 - 22 * i) * side), Color("2e1a1c"), 3)
		var rim := Felt.lathe([Vector2(0.99, 0), Vector2(1.10, 0.09), Vector2(1.17, -0.10)], 0, 0, 14)
		_add("head", rim, 0, spot + Vector3(0, 0, -big * 0.72), Vector3.ONE * big,
			Vector3(-90, 0, 0), Color("dc952e"), 4)
	match look.name:
		"horned":
			_sculpt("frill", FRILL, ["head"])
			for side: int in [-1, 1]:
				_add("head", _cone(size * 0.20, size * 0.72, 10), NAIL, at + Vector3(0.44 * side, 1.34, -0.56) * size, Vector3.ONE, Vector3(-30, 0, -16 * side))
			_add("head", _cone(size * 0.17, size * 0.46, 10), NAIL, at + (snout + Vector3(0, nose.y * 0.92, -nose.z * 0.44)) * size, Vector3.ONE, Vector3(-34, 0, 0))
		"duckbill":
			_add("head", _ball(10), ACCENT, at + Vector3(0, 1.40, 0.52) * size, Vector3(0.24, 0.30, 0.86) * size, Vector3(-32, 0, 0))
		"rex":
			for side: int in [-1, 1]: # Two blunt teeth, more goofy than fierce.
				_add("head", _ball(6), NAIL, at + (snout + Vector3(0.27 * side, -0.13, -nose.z * 0.86)) * size, Vector3(0.060, 0.085, 0.050) * size)
		"plated":
			var places := [Vector3(0, 0.66, 0.055), Vector3(0, 0.545, 0.135), Vector3(0, 0.415, 0.165), Vector3(0, 0.28, 0.175), Vector3(0, 0.175, 0.20)]
			for i in 5:
				var up: float = [0.78, 1.0, 1.12, 0.95, 0.72][i]
				for side: int in [-1, 1]:
					_add(["neck1", "chest", "chest", "hips", "hips"][i], Felt.leaf(0.105 * up, 0.185 * up, 0.030), ACCENT,
						places[i] + Vector3(0.030 * side, 0, 0), Vector3.ONE, Vector3(38 + i * 13, 0, -17 * side))
		"raptor":
			for i in 4:
				_add("head", _ball(8), ACCENT, at + Vector3(0, 1.48 - i * 0.24, 0.10 + i * 0.30) * size, Vector3(0.12, 0.52, 0.20) * size, Vector3(14 + i * 24, 0, 0))
		"longneck":
			for i in 4:
				_add("neck1" if i > 1 else "head", _ball(8), ACCENT, at + Vector3(0, 0.07 - 0.095 * i, 0.112 - i * 0.008), Vector3(0.022, 0.050, 0.044))


## Each guest wears one of these.
func _build_outfits(look: Dictionary, at: Vector3) -> void:
	var size: float = look.head
	var snout: Vector3 = look.snout
	var nose_size: Vector3 = look.nose
	var top := at + Vector3(0, size * 1.28, 0.02)
	var lip := at + (snout + Vector3(0, -0.02, -nose_size.z * 0.97)) * size
	# One crooked paper cone for either outfit. The shader picks the hat.
	for outfit in [1, 2]:
		_add("hat", _cone(size * 0.56, 0.25, 12), CLOTH, top + Vector3(0.040, 0.095, 0.01),
			Vector3.ONE, Vector3(5, 0, -19), Color.WHITE, outfit, Vector4(0, top.y, 0, -2))
		_add("hat", _ball(8), ACCENT, top + Vector3(0.083, 0.216, 0.02),
			Vector3.ONE * 0.044, Vector3.ZERO, Color.WHITE, outfit, Vector4(0, top.y, 0, -3))
	# A cap with the bill over one ear.
	_add("hat", _dome(14), CLOTH, top - Vector3(0, size * 0.34, 0), Vector3(size * 0.96, size * 0.64, size * 0.92), Vector3(4, 0, -9), Color.WHITE, 1)
	_add("hat", _ball(8), ACCENT, top + Vector3(0, size * 0.31, 0), Vector3.ONE * size * 0.13, Vector3.ZERO, Color.WHITE, 1)
	_add("hat", _ball(10), ACCENT, top + Vector3(size * 0.72, -size * 0.34, -size * 0.52),
		Vector3(size * 0.74, 0.020, size * 0.58), Vector3(0, 32, -6), Color.WHITE, 1)
	# 2: an uncle, with a wide straw hat and a big moustache.
	_add("hat", _dome(18), 0, top - Vector3(0, size * 0.10, 0), Vector3(size * 0.66, size * 0.86, size * 0.64), Vector3.ZERO, Color("c6935f"), 2)
	_add("hat", _ball(18), 0, top - Vector3(0, size * 0.10, 0), Vector3(size * 1.34, 0.030, size * 1.28), Vector3(7, 0, 4), Color("c6935f"), 2)
	var ribbon := Felt.lathe([Vector2(size * 0.60, 0.050), Vector2(size * 0.67, 0.034), Vector2(size * 0.66, 0.010)], 0, 0, 14)
	_add("hat", ribbon, ACCENT, top - Vector3(0, size * 0.10, 0), Vector3.ONE, Vector3.ZERO, Color.WHITE, 2)
	for side: int in [-1, 1]:
		_add("head", _ball(10), 0, lip + Vector3(0.26 * side, -0.02, 0.06) * size, Vector3(0.34, 0.135, 0.15) * size, Vector3(0, -18 * side, -14 * side), Color("3b2320"), 2, Vector4(0, lip.y, lip.z, -4))
		_add("head", _ball(8), 0, lip + Vector3(0.56 * side, -0.02, 0.18) * size, Vector3(0.17, 0.085, 0.10) * size, Vector3(0, -30 * side, 38 * side), Color("3b2320"), 2, Vector4(0, lip.y, lip.z, -4))
	# 3: an aunt, with a bow and beads.
	for side: int in [-1, 1]:
		_add("hat", _ball(10), ACCENT, top + Vector3(0.42 * side + 0.30, 0.10, -0.12) * size, Vector3(0.44, 0.33, 0.20) * size, Vector3(0, 0, 24 * side), Color.WHITE, 3)
	_add("hat", _ball(8), SLEEVE, top + Vector3(0.30, 0.06, -0.26) * size, Vector3.ONE * 0.16 * size, Vector3.ZERO, Color.WHITE, 3)
	for i in 9:
		var angle := lerpf(-1.9, 1.9, i / 8.0)
		_add("chest", _ball(6), 0, Vector3(sin(angle) * 0.128 * look.wide, 0.580 - cos(angle) * 0.022, -cos(angle) * 0.126), Vector3.ONE * 0.020, Vector3.ZERO, Color("f6ecd8"), 3)
	# 4: a grandmother, with white hair in a bun and flowers.
	_add("hat", _dome(14), 0, top + Vector3(0, -size * 0.52, size * 0.13), Vector3(size * 1.06, size * 0.76, size * 1.0), Vector3(12, 0, 0), Color("ece6df"), 4)
	_add("hat", _ball(10), 0, top + Vector3(0, size * 0.34, size * 0.26), Vector3.ONE * size * 0.42, Vector3.ZERO, Color("ece6df"), 4)
	for i in 3:
		_add("hat", _ball(8), [ACCENT, SLEEVE, ACCENT][i], top + Vector3((i - 1) * 0.34, 0.16 - absf(i - 1) * 0.07, -0.34) * size, Vector3(0.19, 0.19, 0.12) * size, Vector3(-30, 0, 0), Color.WHITE, 4)


# --- Making one mesh --------------------------------------------------------

static func _open_shelf() -> void:
	if not _shelf.is_empty():
		return
	var all: Node = load("res://models/crowd/crowd.glb").instantiate()
	for piece in all.find_children("*", "MeshInstance3D", true, false):
		_shelf[String(piece.name)] = (piece as MeshInstance3D).mesh.surface_get_arrays(0)
	all.free()


## Puts on a sculpted piece. It bends along the bones it is given. The left
## side mirrors the right one.
func _sculpt(piece: String, part: int, bones: Array, outfit := 0, side := 1, eye := Vector4.ZERO) -> void:
	var arrays: Array = (_shelf["%s_%s" % [SHAPES[shape].name, piece]] as Array).duplicate(true)
	if side < 0:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in points.size():
			points[i].x *= -1.0
			normals[i].x *= -1.0
		for i in range(0, order.size(), 3):
			var other := order[i]
			order[i] = order[i + 1]
			order[i + 1] = other
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = order
	if bones.size() == 1:
		_parts.append([arrays, part, null, outfit, eye, skeleton.find_bone(bones[0])])
		return
	# Each point belongs to the two nearest bones along the line.
	var held := PackedInt32Array()
	var weights := PackedFloat32Array()
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var best := 0
		var share := 0.0
		for i in bones.size() - 1:
			var from: Vector3 = _rest[bones[i]]
			var along: Vector3 = _rest[bones[i + 1]] - from
			var far := (point - from).dot(along) / along.length_squared()
			if far > 0.0 or i == 0:
				best = i
				share = smoothstep(0.45, 1.25, far)
		held.append_array([skeleton.find_bone(bones[best]), skeleton.find_bone(bones[best + 1]), 0, 0])
		weights.append_array([1.0 - share, share, 0, 0])
	arrays[Mesh.ARRAY_BONES] = held
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	_parts.append([arrays, part, null, outfit, eye, -1])


static func _ball(around: int) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = around
	ball.rings = maxi(around / 2 - 1, 2)
	return ball


static func _dome(around := 10) -> SphereMesh:
	var dome := _ball(around)
	dome.is_hemisphere = true
	dome.height = 1.0
	dome.rings = 4
	return dome


static func _cone(radius: float, tall: float, around := 5) -> CylinderMesh:
	var cone := Felt.tube(radius, 0.004, tall)
	cone.radial_segments = around
	cone.rings = 0
	cone.cap_top = false
	return cone


## Places a stiff part in puppet space, on a bone.
func _add(bone_name: String, shape_mesh: Mesh, part: int, at: Vector3, scaled := Vector3.ONE, turned := Vector3.ZERO,
		color := Color.WHITE, outfit := 0, eye := Vector4.ZERO) -> void:
	# Positive w carries eye size. Negative w marks adjustable details.
	if bone_name == "hat" and outfit <= 2 and eye.w == 0:
		eye = Vector4(at.x, at.y, at.z, -1)
	if shape_mesh is CylinderMesh:
		shape_mesh.radial_segments = mini(shape_mesh.radial_segments, 12)
	var arrays := shape_mesh.surface_get_arrays(0) if shape_mesh is ArrayMesh else (shape_mesh as PrimitiveMesh).get_mesh_arrays()
	if part in [BUTTON, PUPIL, MUZZLE]:
		var uv := PackedVector2Array()
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			uv.append(Vector2(point.x, point.y))
		arrays[Mesh.ARRAY_TEX_UV] = uv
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
	var head: Vector3 = _rest.head
	var face := [skeleton.find_bone("head"), skeleton.find_bone("jaw"), skeleton.find_bone("hat")]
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
		var pivot := head.y if part[5] in face else 0.0
		var tints: Variant = arrays[Mesh.ARRAY_COLOR] if part[2] == null else null
		for i in many:
			normals.append((arrays[Mesh.ARRAY_NORMAL][i] as Vector3).normalized())
			colors.append(Color(tints[i] if tints != null else part[2], part[1] / 20.0))
			eyes_at.append_array([part[4].x, part[4].y, part[4].z, part[4].w])
			if part[5] >= 0:
				holds.append_array([part[5], 0, 1.0, pivot])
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
	var squash := 1.0
	var feet := {-1: Vector3.ZERO, 1: Vector3.ZERO} # How far each is off its spot on the floor.
	turn("chest", Vector3.ZERO)
	turn("tail1", Vector3.ZERO)
	match act:
		Act.SULK:
			lean = Vector3(-0.14, 0.28, -0.13)
			_bend_neck(Vector3(-0.11, -0.48, 0.29 + sin(beat) * 0.06))
			_arms(0.15, -0.12, 0.15)
			turn("jaw", Vector3.ZERO)
		Act.FOLD:
			lean = Vector3(0.05, sin(beat) * 0.12, 0)
			_bend_neck(Vector3(-0.24, -0.24, 0.13 * sin(beat * 2.0)))
			for side: int in [-1, 1]:
				turn("arm%d_1" % side, Vector3(1.48 + side * 0.23, 0, 0.08 * side))
				turn("arm%d_2" % side, Vector3(0.20, 0, -side * 1.04))
			turn("jaw", Vector3.ZERO)
		Act.WHISPER:
			lean = Vector3(-0.03, 0, 0.055)
			_bend_neck(Vector3(0.06, 0.26, -0.19))
			_arms(0.35, 0.12, 0.56)
			turn("arm1_1", Vector3(1.38, 0, 0.17))
			turn("arm1_2", Vector3(1.59, 0, -0.3))
			turn("jaw", Vector3(-0.5 if i % 4 < 2 and i < 14 else -0.08, 0, 0))
		Act.CHAT:
			lean = Vector3(0, sin(beat) * 0.12, sin(beat) * 0.05)
			_bend_neck(Vector3(-0.08 + 0.10 * sin(beat * 3.0), sin(beat * 2.0) * 0.35, sin(beat) * 0.16))
			_arms(0.25, 0.25, 0.3)
			turn("arm1_1", Vector3(1.2 + 0.45 * sin(beat * 3.0), 0, 0.4))
			turn("arm1_2", Vector3(0.7, 0, 0))
			turn("jaw", Vector3(-0.42 if i % 4 < 2 and i < 16 else -0.05, 0, 0))
		Act.DANCE: # The same step as the family: knees give, one foot up, shoulders against the hips.
			var step := sin(beat * 2.0)
			var give := 0.5 + 0.5 * cos(beat * 4.0)
			lean = Vector3(0, step * 0.20, -step * 0.10)
			slide = Vector3(step * 0.060, 0, 0)
			lift = -0.030 * give
			squash = 1.0 - 0.06 * give + 0.03 * absf(step)
			feet[-1].y = 0.055 * pow(maxf(step, 0.0), 2.0)
			feet[1].y = 0.055 * pow(maxf(-step, 0.0), 2.0)
			turn("chest", Vector3(0, -step * 0.34, step * 0.24))
			turn("tail1", Vector3(0, 0.45 * sin(beat * 2.0 - 0.9), 0))
			_bend_neck(Vector3(-0.05 + 0.10 * cos(beat * 4.0 - 0.7), 0, -0.34 * sin(beat * 2.0 - 0.8)))
			_arms(0.9, 0.5, 0.9, sin(beat * 2.0 - 0.5) * 0.7)
			turn("jaw", Vector3(-0.3, 0, 0))
		Act.CHEER: # Down, up, a moment of nothing, and down harder than they meant to.
			var at := i % 6
			lift = [-0.045, 0.070, 0.150, 0.155, 0.080, -0.055][at]
			squash = [0.90, 1.10, 1.05, 1.0, 1.05, 0.84][at]
			var way := 1.0 if i % 12 < 6 else -1.0
			lean = Vector3([-0.14, 0.10, 0.08, 0.04, 0.0, -0.18][at], 0, 0.10 * way * HOP[at])
			for side: int in [-1, 1]:
				feet[side] = Vector3(0.02 * side, [0.0, 0.035, 0.120, 0.150, 0.095, 0.0][at] + (0.02 if side == way and at in [2, 3] else 0.0), 0)
			_bend_neck(Vector3([-0.10, -0.12, 0.10, 0.22, 0.26, 0.02][at], 0, 0.2 * way * [0.2, 0.5, 0.9, 1.0, 0.8, 0.4][at]))
			_arms([1.3, 1.5, 2.0, 2.35, 2.45, 2.1][at], 0.0, 0.0)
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
			_arms(0.2 if i < 2 else 0.56 + shiver, 0.0 if i < 2 else 1.92, 0.95)
			turn("jaw", Vector3(-0.1 if i < 2 else -0.95, 0, 0))
		Act.FAINT:
			var fall: float = [0.0, 0.25, 0.32, 0.30, 0.22, 0.36, 0.72, 1.25, 1.62, 1.42, 1.56, 1.5][mini(i, 11)]
			# Land on the seat with feet up and the tail tucked to one side.
			var down := clampf((fall - 0.35) / 1.15, 0.0, 1.0)
			lean = Vector3(fall * 0.66, 0, 0.06 * down)
			turn("chest", Vector3(0.29 * down, 0, 0))
			turn("tail1", Vector3(-1.85 * down, 0.82 * down, 0))
			var seat := 0.044 if SHAPES[shape].name == "plated" else 0.006
			lift = seat * down
			slide.z = -0.16 * down
			_bend_neck(Vector3(0.22 - 0.58 * down, 0, 0.28 * down))
			_arms(0.48 if i > 5 else 1.0, 0.45 if i > 5 else 1.9, 0.6 if i < 6 else 0.0)
			turn("jaw", Vector3(-0.7, 0, 0))
		Act.LAUGH:
			var shake := 0.5 + 0.5 * sin(beat * 3.0)
			lean = Vector3(-0.04, 0.11, 0.035 * sin(beat))
			turn("chest", Vector3(-0.24 - 0.34 * shake, 0, 0.12 * sin(beat)))
			lift = 0.012 + 0.015 * shake
			slide.z = 0.095 * shake
			_bend_neck(Vector3(0.27 - 0.34 * shake, 0, 0.22 * sin(beat)))
			_arms(0.0, 0.96, 1.3)
			turn("arm1_1", Vector3(1.28, 0, 1.15))
			turn("arm-1_2", Vector3(0.2, 0, 1.32))
			turn("jaw", Vector3(-0.75 + 0.3 * shake, 0, 0))
	turn("hips", lean)
	var hips := Transform3D(Basis.from_euler(lean).scaled_local(Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))), _rest["hips"] + slide + Vector3.UP * lift)
	skeleton.set_bone_pose_scale(0, hips.basis.get_scale())
	skeleton.set_bone_pose_position(0, hips.origin)
	for side: int in [-1, 1]: # The feet stay on the floor whatever the rest is up to, unless they've fainted.
		var foot := "foot%d" % side
		var id := skeleton.find_bone(foot)
		var local := Transform3D(Basis.IDENTITY, _rest[foot] - _rest["hips"])
		if act != Act.FAINT:
			local = hips.affine_inverse() * Transform3D(Basis.IDENTITY, _rest[foot] + feet[side])
		skeleton.set_bone_pose(id, local)
