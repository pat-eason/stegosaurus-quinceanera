class_name SetPiece
extends RefCounted
## Furniture for the pop-up set, and the garden walls and fountain of the patio.

const IVORY := "fff1cd"
const GOLD := "efa42a"
const ROSE := "cf405c"
const TEAL := "218687"
const BLUE := "234898"
const WOOD := "97472e"
const FACE := Vector3(90, 0, 0)

var _root := Node3D.new()
var _cloth: Dictionary[String, Material] = {}
var _groups: Dictionary = {}
var _cube := Felt.box(Vector3.ONE)
var _bead := Felt.ball(1)
var _loop := TorusMesh.new()


## One piece of furniture, with its back at z = 0 and facing +Z.
static func make(_item: StringName) -> Node3D:
	var piece := SetPiece.new()
	match _item:
		&"window_wall": piece._window()
		&"china_cabinet": piece._cabinet()
		&"sofa": piece._sofa()
		&"lamp": piece._lamp()
	return piece._finish()


static func fountain() -> Node3D:
	var piece := SetPiece.new()
	piece._water()
	return piece._finish()


## A wall for the patio: 4 long, 1.35 high, back at z = 0 and facing +Z.
static func garden_wall() -> Node3D:
	var piece := SetPiece.new()
	piece._patio()
	return piece._finish()


func _init() -> void:
	_bead.radial_segments = 12
	_bead.rings = 6
	_loop.inner_radius = 0.72
	_loop.outer_radius = 1
	_loop.rings = 20
	_loop.ring_segments = 6


func _put(mesh: Mesh, fabric: String, at: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> void:
	if not _cloth.has(fabric):
		_cloth[fabric] = Felt.material(Color(fabric), false)
	if not _groups.has(mesh):
		_groups[mesh] = {}
	if not _groups[mesh].has(fabric):
		_groups[mesh][fabric] = []
	var basis := Basis.from_euler(turn * PI / 180) * Basis.from_scale(size)
	_groups[mesh][fabric].append(Transform3D(basis, at))


# Batch scraps cut from the same template and cloth together.
func _finish() -> Node3D:
	for mesh: Mesh in _groups:
		for fabric: String in _groups[mesh]:
			var spots: Array = _groups[mesh][fabric]
			if spots.size() == 1:
				Felt.add(_root, mesh, _cloth[fabric]).transform = spots[0]
				continue
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = spots.size()
			for i in spots.size():
				batch.set_instance_transform(i, spots[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = batch
			node.material_override = _cloth[fabric]
			_root.add_child(node)
	return _root


func _box(fabric: String, at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void:
	_put(_cube, fabric, at, size, turn)


func _oval(fabric: String, at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void:
	_put(_bead, fabric, at, size, turn)


func _seam(at: Vector3, count: int, step: Vector3, color := IVORY) -> void:
	var places: Array[Transform3D] = []
	for i in count:
		places.append(Transform3D(Basis(Quaternion(Vector3.RIGHT, step.normalized())), at + step * i))
	Felt.stitches(_root, places, Vector3(step.length() * 0.65, 0.012, 0.012), Color(color))


func _window() -> void:
	_cloth["paper"] = Felt.patterned(Felt.Pattern.FLORAL, Color("70bfb2"), Color("bde4cb"), 5)
	_cloth["check"] = Felt.patterned(Felt.Pattern.GINGHAM, Color(IVORY), Color("ee8d20"), 10)
	Felt.add(_root, Felt.box(Vector3(1.3, 1.3, 0.028)), _cloth.paper, Vector3(0, 0.65, 0.026))
	_box("a7deee", Vector3(0, 0.74, 0.01), Vector3(0.84, 0.76, 0.006))
	for i in 3:
		_box(IVORY, Vector3(0, 0.36 + i * 0.38, 0.004), Vector3(0.9, 0.05, 0.008))
		_box(IVORY, Vector3((i - 1) * 0.42, 0.74, 0.004), Vector3(0.05, 0.8, 0.008))
	_seam(Vector3(-0.6, 1.25, 0.012), 21, Vector3.RIGHT * 0.06)
	_box("a76439", Vector3(0, 0.74, 0.046), Vector3(0.91, 0.83, 0.012))
	_box("a7deee", Vector3(0, 0.74, 0.055), Vector3(0.84, 0.76, 0.01))
	_oval("ffcf44", Vector3(0.17, 0.92, 0.061), Vector3(0.106, 0.106, 0.008))
	for i in 3:
		_oval(IVORY, Vector3(-0.22 + i * 0.068, 0.84, 0.062), Vector3(0.075, 0.047 + 0.038 * (i % 2), 0.005))
		_box(IVORY, Vector3(0, 0.36 + i * 0.38, 0.068), Vector3(0.89, 0.037, 0.018))
		_box(IVORY, Vector3((i - 1) * 0.42, 0.74, 0.068), Vector3(0.034, 0.79, 0.019))
	_box(WOOD, Vector3(0, 1.19, 0.077), Vector3(1.14, 0.036, 0.035))
	_box(IVORY, Vector3(0, 0.32, 0.077), Vector3(1.09, 0.055, 0.086))
	_box(TEAL, Vector3(0, 0.062, 0.06), Vector3(1.3, 0.124, 0.04))
	var curtain := Felt.lathe([Vector2(0.13, 0.45), Vector2(0.164, 0.32), Vector2(0.12, 0.09),
		Vector2(0.058, -0.13), Vector2(0.14, -0.39)], 8, 0.024)
	for s in [-1, 1]:
		_put(curtain, "check", Vector3(0.4 * s, 0.74, 0.091), Vector3(1, 1, 0.17), Vector3(0, 0, 7 * s))
		_oval(ROSE, Vector3(0.415 * s, 0.61, 0.097), Vector3(0.085, 0.035, 0.02))
		_oval(GOLD, Vector3(0.57 * s, 1.19, 0.077), Vector3.ONE * 0.039)
	for i in 7:
		_oval(ROSE, Vector3((i - 3) * 0.145, 1.15, 0.101), Vector3(0.096, 0.084, 0.019))
	_seam(Vector3(-0.6, 0.083, 0.081), 21, Vector3.RIGHT * 0.06)


func _cabinet() -> void:
	_cloth["liner"] = Felt.patterned(Felt.Pattern.STRIPES, Color("67332e"), Color("773f33"), 15)
	_cloth["china"] = Felt.patterned(Felt.Pattern.FLORAL, Color(IVORY), Color(BLUE), 15, false, Color(TEAL))
	Felt.add(_root, Felt.box(Vector3(0.94, 1.07, 0.042)), _cloth.liner, Vector3(0, 0.615, 0.039))
	for s in [-1, 1]:
		_box("bc673d", Vector3(0.39 * s, 0.61, 0.01), Vector3(0.09, 1.06, 0.02))
		_seam(Vector3(0.39 * s, 0.14, 0), 17, Vector3.UP * 0.06)
		_box(WOOD, Vector3(0.436 * s, 0.62, 0.19), Vector3(0.068, 1.08, 0.29))
		_box("bc673d", Vector3(0.21 * s, 0.235, 0.206), Vector3(0.399, 0.28, 0.31))
		_box(WOOD, Vector3(0.21 * s, 0.235, 0.365), Vector3(0.32, 0.21, 0.012))
		_oval(GOLD, Vector3(0.1 * s, 0.24, 0.374), Vector3(0.034, 0.034, 0.026))
		for z in [0.077, 0.31]:
			_oval(WOOD, Vector3(0.4 * s, 0.06, z), Vector3.ONE * 0.06)
	for y in [0.104, 0.39, 0.72, 1.1]:
		_box(WOOD, Vector3(0, y, 0.175 if y > 0.7 else 0.2), Vector3(1, 0.055, 0.35 if y > 0.7 else 0.4))
		_seam(Vector3(-0.45, y, 0.351 if y > 0.7 else 0.401), 16, Vector3.RIGHT * 0.06, "ffcc86")
	for i in 7:
		var h := 0.063 + 0.06 * sin(i * PI / 6)
		_oval("b86035", Vector3((i - 3) * 0.132, 1.125, 0.3), Vector3(0.099, h, 0.057))
		_oval(GOLD, Vector3((i - 3) * 0.132, 1.142, 0.356), Vector3.ONE * 0.016)
	var plate := Felt.lathe([Vector2(0, 0), Vector2(0.077, 0), Vector2(0.122, 0.026),
		Vector2(0.125, 0.012), Vector2(0.075, -0.019), Vector2(0, -0.019)])
	var cup := Felt.lathe([Vector2(0, 0.025), Vector2(0.055, 0.05), Vector2(0.077, 0.131),
		Vector2(0.09, 0.131), Vector2(0.073, 0.046), Vector2(0.043, 0), Vector2(0, 0)])
	for i in 3:
		var at := Vector3((i - 1) * 0.266, 0.872, 0.295)
		_put(plate, "china", at, Vector3.ONE, Vector3(68, 0, 0))
		_put(_loop, BLUE, at + Vector3(0, 0.01, 0.023), Vector3(0.127, 0.062, 0.127), Vector3(68, 0, 0))
		var foot := Vector3((i - 1) * 0.26 - 0.015, 0.427, 0.288)
		_put(plate, IVORY, foot, Vector3.ONE * 0.88)
		_put(cup, "china", foot)
		_put(_loop, IVORY, foot + Vector3(0.095, 0.08, 0), Vector3.ONE * 0.048, FACE)
		_put(_loop, BLUE, foot + Vector3.UP * 0.13, Vector3(0.091, 0.045, 0.091))


# Round a stuffed square by pulling the sphere's corners out.
func _pillow() -> ArrayMesh:
	var arrays := Felt.ball(1).get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		for axis in 3:
			var v := points[i][axis]
			points[i][axis] = signf(v) * pow(absf(v), 0.46)
			normals[i][axis] = signf(v) * pow(absf(v), 1.54)
		normals[i] = normals[i].normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _sofa() -> void:
	var puff := _pillow()
	_cloth["quilt"] = Felt.patterned(Felt.Pattern.QUILT, Color("c43c54"), Color("fff1cd"), 3, false, Color("208787"))
	_cloth["rose"] = Felt.patterned(Felt.Pattern.FLORAL, Color("b22d52"), Color("ff9781"), 5)
	_cloth["check"] = Felt.patterned(Felt.Pattern.GINGHAM, Color("f79063"), Color(ROSE), 6)
	_put(puff, ROSE, Vector3(0, 0.155, 0.29), Vector3(0.713, 0.105, 0.283))
	_put(puff, "rose", Vector3(0, 0.408, 0.12), Vector3(0.695, 0.292, 0.12))
	# A thin vinyl slipcover catches the key light over both seat pads.
	var vinyl := StandardMaterial3D.new()
	vinyl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vinyl.albedo_color = Color(0.93, 0.99, 1, 0.105)
	vinyl.roughness = 0.22
	vinyl.metallic_specular = 0.85
	_cloth["vinyl"] = vinyl
	for s in [-1, 1]:
		_put(puff, "vinyl", Vector3(0.257 * s, 0.278, 0.366), Vector3(0.264, 0.11, 0.234))
		_put(puff, "check", Vector3(0.628 * s, 0.34, 0.32), Vector3(0.122, 0.163, 0.28))
		_put(puff, "quilt", Vector3(0.257 * s, 0.278, 0.366), Vector3(0.262, 0.108, 0.232))
		for z in [0.11, 0.48]:
			_oval(WOOD, Vector3(0.57 * s, 0.069, z), Vector3.ONE * 0.069)
		for x in [0.21, 0.409]:
			Felt.button(_root, Vector3(x * s, 0.513, 0.238), FACE, 0.036, Color(GOLD))
		Felt.button(_root, Vector3(0.628 * s, 0.35, 0.6), FACE, 0.048, Color(TEAL))
	_seam(Vector3(-0.6, 0.154, 0.574), 21, Vector3.RIGHT * 0.06)
	_put(Felt.lathe([Vector2(0, 0.01), Vector2(0.12, 0.008), Vector2(0.17, 0)], 12, 0.012),
		IVORY, Vector3(0, 0.555, 0.25), Vector3(1, 1, 0.68), Vector3(86, 0, 0))
	for j in 8:
		var angle := j * PI / 4
		_oval("cf9873", Vector3(0.086 * cos(angle), 0.555 + 0.058 * sin(angle), 0.259 - 0.004 * sin(angle)), Vector3(0.022, 0.012, 0.004), Vector3(0, 0, j * 45))
	for i in 14:
		var a := TAU * i / 14
		_put(_loop, IVORY, Vector3(0.18 * cos(a), 0.555 + 0.115 * sin(a), 0.25 - 0.008 * sin(a)), Vector3.ONE * 0.04, Vector3(86, 0, 0))


func _lamp() -> void:
	_put(Felt.lathe([Vector2(0, 0.98), Vector2(0.047, 0.95), Vector2(0.029, 0.79),
		Vector2(0.029, 0.32), Vector2(0.066, 0.22), Vector2(0.054, 0.138),
		Vector2(0.159, 0.085), Vector2(0.194, 0.046), Vector2(0.19, 0), Vector2(0, 0)]), WOOD, Vector3(0, 0, 0.25))
	for y in [0.23, 0.81, 0.93]:
		_oval(GOLD, Vector3(0, y, 0.25), Vector3(0.071, 0.044, 0.071))
	Felt.stitch_ring(_root, Vector3(0, 0.073, 0.25), 0.172, 23, Vector3(0.03, 0.012, 0.012))
	var shade := Node3D.new()
	_root.add_child(shade)
	shade.position = Vector3(0, 0.973, 0.25)
	shade.rotation_degrees.z = -8
	var print_mat := Felt.patterned(Felt.Pattern.FLORAL, Color("ffd563"), Color(ROSE), 9, false, Color("fffcdb"))
	Felt.add(shade, Felt.lathe([Vector2(0, 0.332), Vector2(0.14, 0.332), Vector2(0.156, 0.235),
		Vector2(0.192, 0.113), Vector2(0.236, 0), Vector2(0, 0)], 14, 0.012), print_mat)
	Felt.add(shade, Felt.ball(0.05), Felt.material(Color(TEAL), false), Vector3.UP * 0.353)
	var trim := Felt.material(Color(ROSE), false)
	for y in [0, 0.33]:
		var radius := 0.244 if y == 0 else 0.145
		Felt.add(shade, Felt.tube(radius, radius, 0.029), trim, Vector3.UP * y)
		Felt.stitch_ring(shade, Vector3.UP * y, radius, 30, Vector3(0.023, 0.01, 0.01))
	var fringe: Array[Transform3D] = []
	var tassel := Felt.lathe([Vector2(0.009, 0), Vector2(0.016, -0.047), Vector2(0.033, -0.107)], 6, 0.005)
	for i in 60:
		var angle := TAU * i / 60
		var at := Vector3(sin(angle), 0, cos(angle)) * 0.228
		fringe.append(Transform3D(Basis(Vector3.BACK, PI / 2), at - Vector3.UP * 0.043))
		if i % 5 == 0:
			_put(tassel, ROSE, shade.transform * at, Vector3.ONE, shade.rotation_degrees)
			_oval(GOLD, shade.transform * (at - Vector3.UP * 0.043), Vector3.ONE * 0.023)
	Felt.stitches(shade, fringe, Vector3(0.093, 0.015, 0.015), Color("ffe799"))


func _tile(at: Vector3, yaw: float, side: float, alternate: bool) -> void:
	var turn := Vector3(0, yaw, 0)
	var facing := Basis(Vector3.UP, deg_to_rad(yaw))
	_box(TEAL if alternate else BLUE, at, Vector3(side, side, 0.018), turn)
	_box(IVORY, at + facing.z * 0.011, Vector3(side * 0.63, side * 0.63, 0.006), turn + Vector3(0, 0, 45))
	for i in 4:
		var a := i * PI / 2
		_oval(BLUE if alternate else TEAL, at + facing * Vector3(sin(a) * side * 0.19, cos(a) * side * 0.19, 0.015),
			Vector3(side * 0.085, side * 0.15, 0.005), turn + Vector3(0, 0, -90 * i))
	_oval(GOLD, at + facing.z * 0.021, Vector3(side * 0.11, side * 0.11, 0.005), turn)


func _water() -> void:
	var aqua := "4dcaca"
	_put(Felt.tube(0.39, 0.39, 0.157), IVORY, Vector3.UP * 0.079)
	_put(Felt.tube(0.425, 0.425, 0.03), BLUE, Vector3.UP * 0.016)
	for i in 20:
		_tile(Basis(Vector3.UP, i * TAU / 20).z * 0.395 + Vector3.UP * 0.092, i * 18, 0.117, i % 2 == 0)
	_put(_loop, BLUE, Vector3.UP * 0.165, Vector3(0.43, 0.26, 0.43))
	_put(Felt.tube(0.36, 0.36, 0.015), aqua, Vector3.UP * 0.162)
	_put(Felt.lathe([Vector2(0, 0.473), Vector2(0.21, 0.473), Vector2(0.219, 0.452),
		Vector2(0.089, 0.37), Vector2(0.052, 0.31), Vector2(0.115, 0.166)]), BLUE, Vector3.ZERO)
	_put(_loop, GOLD, Vector3.UP * 0.46, Vector3(0.227, 0.16, 0.227))
	_oval(aqua, Vector3.UP * 0.477, Vector3(0.19, 0.026, 0.19))
	Felt.stitch_ring(_root, Vector3.UP * 0.416, 0.166, 18, Vector3(0.044, 0.014, 0.014), true)
	var jet := _ribbon()
	for i in 6:
		var radial := Basis(Vector3.UP, i * TAU / 6)
		_put(jet, aqua if i % 2 else "a0eee6", Vector3.ZERO, Vector3.ONE, Vector3(0, i * 60, 0))
		_oval(IVORY, radial * Vector3(0, 0.17, 0.31), Vector3(0.044, 0.023, 0.045))
	var bloom := Felt.lathe([Vector2(0, 0.048), Vector2(0.043, 0.033), Vector2(0.061, 0)], 9, 0.014)
	for i in 8:
		var a := i * PI / 4 + 0.27
		var at := Vector3(sin(a) * 0.368, 0.196, cos(a) * 0.368)
		_put(bloom, "ed681c", at)
		_put(bloom, GOLD, at + Vector3.UP * 0.024, Vector3.ONE * 0.79, Vector3(0, 20, 0))


func _patio() -> void:
	_box("efa668", Vector3(0, 0.643, 0.057), Vector3(4, 1.286, 0.114))
	_box("b74c36", Vector3(0, 1.288, 0.074), Vector3(4, 0.098, 0.148))
	_box(IVORY, Vector3(0, 0.24, 0.12), Vector3(4, 0.28, 0.02))
	_box("b74c36", Vector3(0, 0.057, 0.073), Vector3(4, 0.114, 0.146))
	for i in 20:
		_tile(Vector3(-1.9 + i * 0.2, 0.24, 0.136), 0, 0.192, i % 2 == 0)
	var thread: Array[Transform3D] = []
	for i in 50:
		var x := -1.96 + i * 0.08
		thread.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 1.339, 0.075)))
		thread.append(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, 1.296, 0.149)))
	Felt.stitches(_root, thread, Vector3(0.105, 0.022, 0.022))
	_seam(Vector3(-1.96, 1.335, 0.15), 50, Vector3.RIGHT * 0.08)
	var leaf := Felt.leaf(0.044, 0.134, 0.014)
	var flower := Felt.lathe([Vector2(0, 0.023), Vector2(0.046, 0.018), Vector2(0.066, 0)], 5, 0.018)
	for k in 7:
		var length := 5 + (k * 5) % 6
		for i in length:
			var x := -1.7 + k * 0.55 + 0.086 * sin(i * 0.87 + k)
			var at := Vector3(x, 1.256 - i * 0.068, 0.145)
			for s in [-1, 1]:
				_put(leaf, "39704a" if s == 1 else "689744", at, Vector3.ONE, Vector3(125 * s + sin(i) * 27, 90, 0))
			if i < 5 or i % 2 == 0:
				at += Vector3(0.058 * cos(i * 3), 0, 0.019 + 0.003 * (i % 2))
				_put(flower, "d92968" if i % 2 else "ff6487", at, Vector3.ONE, Vector3(90, i * 41, 0))
				_oval(IVORY, at + Vector3.BACK * 0.023, Vector3.ONE * 0.009)
	for s in [-1, 1]:
		var at := Vector3(0.88 * s, 0.781, 0.15)
		_oval(WOOD, at, Vector3(0.124, 0.2, 0.033))
		_oval("ffdf74", at, Vector3(0.096, 0.173, 0.046))
		for y in [-0.14, 0.14]:
			_box(WOOD, at + Vector3(0, y, 0.02), Vector3(0.224, 0.043, 0.05))
		_box(WOOD, at + Vector3.BACK * 0.043, Vector3(0.02, 0.29, 0.014))

# A flattened satin cord swept along a parabola.
func _ribbon() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 21:
		var t := j / 20.0
		var point := Vector3(0, 0.49 + 1.42 * t - 1.74 * t * t, 0.31 * t)
		var normal := Vector3(0, 0.31, 3.48 * t - 1.42).normalized()
		for k in 8:
			var angle := TAU * k / 8
			tool.add_vertex(point + Vector3.RIGHT * cos(angle) * 0.023 + normal * sin(angle) * 0.009)
	for j in 20:
		for k in 8:
			var a := j * 8 + k
			var b := j * 8 + (k + 1) % 8
			for index: int in [a, a + 8, b, b, a + 8, b + 8]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
