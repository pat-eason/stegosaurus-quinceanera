class_name Pantry
extends RefCounted
## Stitched felt food for the recipe table.

const CREAM := Color("fff1cf")
const BERRY := Color("cf3153")
const JADE := Color("218882")


## One ingredient, standing at the origin and facing +Z.
static func make(_item: StringName) -> Node3D:
	var root := Node3D.new()
	root.name = _item
	match _item:
		&"flour": _flour(root)
		&"eggs": _eggs(root)
		&"milk": _milk(root)
		&"cinnamon": _cinnamon(root)
		&"hot_sauce": _sauce(root)
		&"button": _button(root)
		&"tortilla": _tortillas(root)
		&"beans": _beans(root)
		&"cheese": _cheese(root)
		&"salsa": _salsa(root)
		&"frosting": _frosting(root)
	return root


## Abuela's mixing bowl, open at the top.
static func bowl() -> Node3D:
	var root := Node3D.new()
	var glaze := Felt.patterned(Felt.Pattern.FLORAL, JADE, CREAM, 7.0)
	Felt.add(root, turned([0, 120, 280, 230, 410, 390, 440, 390, 405, 210, 320, 65, 210, 0]), glaze)
	Felt.add(root, turned([395, 350, 405, 397, 440, 402, 455, 380, 448, 345, 420, 340]), plain("e54667"))
	Felt.stitch_ring(root, Vector3.UP * 0.4, 0.425, 36, Vector3(0.045, 0.016, 0.016))
	Felt.add(root, turned([0, 305, 135, 316, 240, 283, 320, 298, 375, 287, 365, 245], 5, 8), plain("f2b84e"))
	Felt.add(root, _batter_swirl(), plain("ffdf89"))
	return root


## A raised ribbon that tapers back into the batter at both ends.
static func _batter_swirl() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 97:
		var t := i / 96.0
		var angle := t * 10.6
		var radius := 0.022 + t * 0.286
		var lift := minf(1.0, minf(t, 1.0 - t) * 10.0)
		var height := 0.308 - maxf(0.0, radius - 0.13) * 0.145
		for j in 7:
			var arc := j * PI / 6
			var r := radius - cos(arc) * 0.042 * lift
			tool.add_vertex(Vector3(sin(angle) * r, height + sin(arc) * 0.039 * lift, cos(angle) * r))
			if i > 0 and j > 0:
				var k := i * 7 + j
				for corner: int in [k - 8, k - 1, k - 7, k - 7, k - 1, k]:
					tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


static func plain(hex: String) -> Material:
	return Felt.material(Color(hex), false)


## Radius/height pairs in thousandths of a tile, from crown to hem.
static func turned(points: Array[int], waves := 0, depth := 0) -> Mesh:
	var profile: Array[Vector2] = []
	for i in range(0, points.size(), 2):
		profile.append(Vector2(points[i], points[i + 1]) * 0.001)
	return Felt.lathe(profile, waves, depth * 0.001)


static func batch(parent: Node3D, mesh: Mesh, mat: Material, poses: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	parent.add_child(node)


static func pose(at: Vector3, angles := Vector3.ZERO, size := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(angles * (PI / 180.0)) * Basis.from_scale(size), at)


static func _bow(parent: Node3D, at: Vector3, mat: Material) -> void:
	var loops: Array[Transform3D] = []
	for side: int in [-1, 1]:
		loops.append(pose(at + Vector3(side * 0.067, 0.026, 0), Vector3(0, 0, side * 22), Vector3(1, 0.58, 0.37)))
		loops.append(pose(at + Vector3(side * 0.046, -0.05, 0), Vector3(0, 0, side * 48), Vector3(1, 0.32, 0.22)))
	batch(parent, Felt.ball(0.075), mat, loops)
	Felt.button(parent, at + Vector3(0, 0, 0.028), Vector3(65, 0, 0), 0.038, CREAM)


static func _flour(root: Node3D) -> void:
	var canvas := Felt.material(Color("e8be83"), true, false, 0.009)
	Felt.add(root, turned([0, 470, 92, 465, 201, 379, 238, 285, 256, 88, 222, 0], 6, 12), canvas)
	Felt.add(root, turned([0, 476, 122, 570, 163, 590, 158, 552, 87, 450], 8, 33), canvas)
	var cord := Felt.patterned(Felt.Pattern.GINGHAM, CREAM, BERRY, 21.0)
	Felt.add(root, Felt.tube(0.129, 0.115, 0.055), cord, Vector3.UP * 0.46)
	_bow(root, Vector3(0, 0.46, 0.153), Felt.material(BERRY, false))
	var patch := Felt.add(root, Felt.tube(0.142, 0.14, 0.046), plain("fff1ce"), Vector3(0, 0.245, 0.225),
		Vector3.ONE, Vector3(75, 0, 0))
	Felt.stitch_ring(patch, Vector3.UP * 0.024, 0.124, 16, Vector3(0.029, 0.01, 0.01), false, BERRY)
	var wheat: Array[Transform3D] = []
	for i in 6:
		var side := 1 if i % 2 else -1
		wheat.append(pose(Vector3(side * 0.026, 0.027, 0.049 - i * 0.023), Vector3(0, -side * 38, 0), Vector3(0.52, 0.28, 1)))
	var gold := plain("bc681e")
	batch(patch, Felt.ball(0.041), gold, wheat)
	Felt.add(patch, Felt.pill(0.007, 0.17), gold, Vector3(0, 0.028, 0.014), Vector3.ONE, Vector3(90, 0, 0))


static func _eggs(root: Node3D) -> void:
	Felt.add(root, turned([0, 78, 198, 96, 255, 163, 275, 140, 240, 42, 164, 0], 12, 11),
		Felt.patterned(Felt.Pattern.THREAD, Color("cc8134"), CREAM, 28.0))
	Felt.stitch_ring(root, Vector3.UP * 0.15, 0.262, 28, Vector3(0.063, 0.018, 0.026), true)
	var egg := turned([0, 161, 42, 149, 83, 102, 110, 19, 111, -45, 84, -106, 0, -136])
	batch(root, egg, Felt.material(Color("fff6e6"), true, false, 0.006), [
		pose(Vector3(-0.119, 0.213, 0.059), Vector3(-9, 0, 18)), pose(Vector3(0.119, 0.21, 0.059), Vector3(-5, 0, -14)),
		pose(Vector3(0, 0.234, -0.128), Vector3(-10, 0, 4))])


static func _milk(root: Node3D) -> void:
	var blue := plain("318dcf")
	Felt.add(root, Felt.box(Vector3(0.37, 0.44, 0.32)), plain("fff9eb"), Vector3.UP * 0.22)
	var roof := PrismMesh.new()
	roof.size = Vector3(0.32, 0.149, 0.37)
	Felt.add(root, roof, blue, Vector3.UP * 0.514, Vector3.ONE, Vector3(0, 90, 0))
	var seam: Array[Transform3D] = []
	for i in 8:
		seam.append(pose(Vector3((i - 3.5) * 0.046, 0.611, 0.013)))
	Felt.stitches(root, seam, Vector3(0.029, 0.01, 0.01))
	Felt.add(root, Felt.box(Vector3(0.375, 0.065, 0.025)), blue, Vector3.UP * 0.61)
	var check := Felt.patterned(Felt.Pattern.GINGHAM, CREAM, Color("2583d0"), 12.0)
	Felt.add(root, Felt.box(Vector3(0.377, 0.115, 0.327)), check, Vector3.UP * 0.06)
	Felt.add(root, Felt.ball(0.125), blue, Vector3(0, 0.275, 0.16), Vector3(1, 1, 0.16))
	Felt.add(root, turned([0, 90, 29, 33, 60, -25, 54, -66, 0, -85]), plain("ffffff"),
		Vector3(0, 0.28, 0.18), Vector3(1, 1, 0.24))
	root.rotation.y = -0.31


static func _cinnamon(root: Node3D) -> void:
	var bundle := Node3D.new()
	root.add_child(bundle)
	bundle.position.y = 0.166
	bundle.rotation_degrees = Vector3(90, -46, 0)
	var sticks: Array[Transform3D] = []
	for i in 3:
		var angle := i * TAU / 3.0
		sticks.append(pose(Vector3(sin(angle) * 0.109, 0.023 * (i - 1), cos(angle) * 0.109)))
	batch(bundle, turned([0, 260, 84, 260, 97, 250, 96, -260, 0, -260]), plain("99431f"), sticks)
	var curls: Array[Transform3D] = []
	for stick in sticks:
		for i in 34:
			var a := i * 0.39
			var p := Vector3(sin(a), 0, cos(a)) * (0.014 + i * 0.0024)
			curls.append(stick * pose(p + Vector3.UP * 0.261, Vector3(0, rad_to_deg(a), 0), Vector3(2.1, 0.55, 1)))
	Felt.stitches(bundle, curls, Vector3(0.023, 0.022, 0.021), Color("f2a357"))
	Felt.add(bundle, Felt.tube(0.215, 0.215, 0.104), Felt.patterned(Felt.Pattern.DOTS, BERRY, CREAM, 21.0))
	Felt.stitch_ring(bundle, Vector3.UP * 0.043, 0.216, 24, Vector3(0.035, 0.01, 0.01))
	var knot := Node3D.new()
	bundle.add_child(knot)
	knot.rotation.x = PI
	_bow(knot, Vector3(0, 0, 0.213), plain("ec3558"))


static func _sauce(root: Node3D) -> void:
	Felt.add(root, turned([0, 561, 70, 561, 81, 461, 155, 399, 176, 352, 176, 35, 148, 0]), plain("de251c"))
	Felt.add(root, turned([0, 639, 68, 639, 89, 614, 89, 535], 12, 5), plain("367442"))
	Felt.stitch_ring(root, Vector3.UP * 0.555, 0.091, 14, Vector3(0.023, 0.011, 0.011))
	Felt.add(root, Felt.tube(0.18, 0.18, 0.213), plain("ffb51e"), Vector3.UP * 0.222)
	Felt.stitch_ring(root, Vector3.UP * 0.13, 0.182, 22, Vector3(0.032, 0.012, 0.012))
	var dark := plain("401932")
	var white := plain("fff7d9")
	var eyes: Array[Transform3D] = []
	var pupils: Array[Transform3D] = []
	var brows: Array[Transform3D] = []
	var glints: Array[Transform3D] = []
	for side: int in [-1, 1]:
		eyes.append(pose(Vector3(side * 0.067, 0.249, 0.17)))
		pupils.append(pose(Vector3(side * 0.048, 0.266, 0.224)))
		brows.append(pose(Vector3(side * 0.07, 0.315, 0.217), Vector3(0, 0, -side * 62)))
		glints.append(pose(Vector3(side * 0.048 - 0.009, 0.284, 0.245)))
	batch(root, Felt.ball(0.064), white, eyes)
	batch(root, Felt.ball(0.029), dark, pupils)
	batch(root, Felt.pill(0.019, 0.151), dark, brows)
	batch(root, Felt.ball(0.009), white, glints)
	Felt.add(root, Felt.ball(0.044), dark, Vector3(0, 0.162, 0.18), Vector3(1, 0.46, 0.23))


static func _button(root: Node3D) -> void:
	var disk := Felt.button(root, Vector3.UP * 0.029, Vector3(0, 20, 0), 0.277, Color("7843ae"))
	var holes: Array[Transform3D] = []
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		holes.append(pose(Vector3(sin(a) * 0.33, 0.17, cos(a) * 0.33), Vector3.ZERO, Vector3(1, 0.3, 1)))
	batch(disk, Felt.ball(0.122), plain("291337"), holes)
	Felt.stitch_ring(disk, Vector3.UP * 0.32, 0.82, 22, Vector3(0.15, 0.044, 0.044), false, Color("ebbdff"))
	Felt.stitches(disk, [pose(Vector3.UP * 0.214, Vector3(0, 45, 0)), pose(Vector3.UP * 0.251,
		Vector3(0, -45, 0))], Vector3(0.7, 0.105, 0.105))


static func _tortillas(root: Node3D) -> void:
	var cloth := Felt.patterned(Felt.Pattern.GINGHAM, CREAM, BERRY, 10.0)
	Felt.add(root, turned([0, 40, 234, 46, 294, 129, 304, 114, 251, 0], 7, 34), cloth)
	var layers: Array[Transform3D] = []
	for i in 5:
		layers.append(pose(Vector3(0.009 * sin(i * 4.0), 0.062 + i * 0.045, 0.006 * cos(i * 3.0)), Vector3(0, 35 * i, 0)))
	batch(root, turned([0, 27, 222, 24, 240, 13, 243, -10, 214, -25], 5, 6), plain("ffda85"), layers)
	var toast: Array[Transform3D] = []
	for i in 19:
		toast.append(pose(Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * sqrt(i) * 0.045 + Vector3.UP * 0.269,
			Vector3(0, i * 42, 0), Vector3(1 + i % 3, 0.27, 1)))
	batch(root, Felt.ball(0.012), plain("c47832"), toast)
	Felt.stitch_ring(root, Vector3.UP * 0.262, 0.213, 25, Vector3(0.032, 0.011, 0.011))


static func _beans(root: Node3D) -> void:
	var clay := plain("b94f28")
	Felt.add(root, turned([0, 249, 186, 249, 195, 304, 232, 302, 236, 270, 213, 239, 252, 160, 231, 59, 166, 0]), clay)
	var handle := TorusMesh.new()
	handle.inner_radius = 0.041
	handle.outer_radius = 0.084
	handle.rings = 16
	handle.ring_segments = 8
	batch(root, handle, clay, [pose(Vector3(-0.24, 0.205, 0), Vector3(90, 0, 0)),
		pose(Vector3(0.24, 0.205, 0), Vector3(90, 0, 0))])
	Felt.add(root, Felt.tube(0.255, 0.255, 0.066), plain("277f80"), Vector3.UP * 0.154)
	Felt.stitch_ring(root, Vector3.UP * 0.154, 0.257, 26, Vector3(0.042, 0.014, 0.014), true)
	Felt.add(root, Felt.tube(0.193, 0.194, 0.02), plain("401b23"), Vector3.UP * 0.266)
	var beans: Array[Transform3D] = []
	var marks: Array[Transform3D] = []
	for i in 15:
		var p := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * sqrt(i) * 0.042
		var bean := pose(p + Vector3.UP * (0.332 - i * 0.003), Vector3(0, i * 79, 0))
		beans.append(bean * pose(Vector3.ZERO, Vector3.ZERO, Vector3(1.44, 1, 1)))
		marks.append(bean * pose(Vector3(0, 0.036, 0.016)))
	batch(root, Felt.ball(0.041), plain("702337"), beans)
	Felt.stitches(root, marks, Vector3(0.036, 0.012, 0.012), Color("eb9980"))


static func _cheese(root: Node3D) -> void:
	var wedge := PrismMesh.new()
	wedge.size = Vector3(0.43, 0.53, 0.235)
	Felt.add(root, wedge, plain("ffbd22"), Vector3.UP * 0.118, Vector3.ONE, Vector3(90, 0, 0))
	var holes: Array[Transform3D] = []
	for p: Vector3 in [Vector3(-0.1, -0.16, 0.054), Vector3(0.078, -0.13, 0.038),
		Vector3(-0.008, 0.022, 0.056), Vector3(0, 0.153, 0.023)]:
		holes.append(pose(Vector3(p.x, 0.235, p.y), Vector3.ZERO, Vector3(p.z, 0.008, p.z)))
	for i in 3:
		holes.append(pose(Vector3(0.175 - i * 0.06, 0.093 + 0.055 * (i % 2), -0.158 + i * 0.148),
			Vector3(0, 22, 90), Vector3(0.041, 0.01, 0.041)))
	batch(root, Felt.ball(1), plain("de7610"), holes)
	Felt.add(root, Felt.box(Vector3(0.432, 0.24, 0.033)), plain("ec6a26"), Vector3(0, 0.12, -0.265))
	var seam: Array[Transform3D] = []
	for i in 9:
		seam.append(pose(Vector3((i - 4) * 0.046, 0.241, -0.265)))
	Felt.stitches(root, seam, Vector3(0.03, 0.01, 0.01))
	root.rotation_degrees.y = -54


static func _salsa(root: Node3D) -> void:
	var stone := plain("444154")
	Felt.add(root, turned([0, 155, 196, 231, 219, 295, 266, 295, 276, 273, 252, 154, 166, 66]), stone)
	var feet: Array[Transform3D] = []
	for i in 3:
		var a := i * TAU / 3
		feet.append(pose(Vector3(sin(a) * 0.154, 0.062, cos(a) * 0.154)))
	batch(root, Felt.tube(0.054, 0.079, 0.124), stone, feet)
	Felt.stitch_ring(root, Vector3.UP * 0.295, 0.242, 23, Vector3(0.041, 0.014, 0.014))
	Felt.add(root, Felt.tube(0.194, 0.215, 0.054), plain("c52121"), Vector3.UP * 0.233)
	var chunks: Array[Transform3D] = []
	var herbs: Array[Transform3D] = []
	for i in 25:
		var p := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * sqrt(i) * 0.036 + Vector3.UP * 0.262
		chunks.append(pose(p, Vector3(i * 11, i * 72, 12)))
		if i % 5 == 1:
			herbs.append(pose(p + Vector3.UP * 0.036, Vector3(0, i * 53, 0)))
	batch(root, Felt.box(Vector3(0.067, 0.051, 0.065)), plain("fa4023"), chunks)
	batch(root, Felt.box(Vector3(0.059, 0.014, 0.034)), plain("75bb34"), herbs)
	Felt.add(root, Felt.pill(0.069, 0.405), stone, Vector3(0.14, 0.367, -0.108), Vector3.ONE, Vector3(-24, 0, -37))


static func _frosting(root: Node3D) -> void:
	var bag := Node3D.new()
	root.add_child(bag)
	bag.rotation_degrees = Vector3(-55, 48, 0)
	bag.position = Vector3(0.191, 0.027, 0.172)
	Felt.add(bag, turned([0, 102, 61, 102, 66, 79, 33, 32, 33, 0]), plain("778298"))
	Felt.add(bag, turned([0, 536, 98, 513, 158, 439, 154, 349, 59, 93], 7, 10),
		Felt.patterned(Felt.Pattern.DOTS, Color("f0548a"), CREAM, 15.0))
	Felt.add(bag, turned([0, 553, 128, 648, 128, 626, 51, 522], 7, 27), plain("ff8bae"))
	Felt.add(bag, Felt.tube(0.095, 0.077, 0.045), plain("269991"), Vector3.UP * 0.528)
	Felt.stitch_ring(bag, Vector3.UP * 0.113, 0.073, 14, Vector3(0.022, 0.009, 0.009))
