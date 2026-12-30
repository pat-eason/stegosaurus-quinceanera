class_name PlaySet
extends Node3D
## The toy room itself, sitting on a craft table among oversized sewing things.
## The big props sell the scale, and the tilt-shift blurs them.

const WALL_HEIGHT := 1.35


static func tile_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - 1.5, 0, cell.y - 1.5)


static func tile_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x + 2.0), floori(point.z + 2.0))


func _ready() -> void:
	_build_table()
	_build_floor()
	_build_walls()
	_build_props()


func _build_table() -> void:
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://shaders/wood.gdshader")
	wood.set_shader_parameter(&"fibers", Felt.fibers())
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	Felt.add(self, plane, wood, Vector3(0, -0.3, 0))


func _build_floor() -> void:
	var card := Felt.material(Color("cfa678"), false)
	Felt.add(self, Felt.box(Vector3(4.3, 0.24, 4.3)), card, Vector3(0, -0.18, 0))
	var pinks := [Felt.material(Color("e59aa6"), false), Felt.material(Color("efdcbc"), false)]
	var marigold := Felt.material(Color("e8ab3a"), false)
	var tile := Felt.box(Vector3(0.97, 0.06, 0.97))
	for row in RoomRules.SIZE:
		for column in RoomRules.SIZE:
			var cell := Vector2i(column, row)
			var mat: Material = marigold if cell in RoomRules.PATH else pinks[(row + column) % 2]
			Felt.add(self, tile, mat, tile_center(cell) - Vector3(0, 0.03, 0))
	Felt.add(self, Felt.box(Vector3(1.0, 0.1, 0.5)), marigold, Vector3(-0.5, -0.14, 2.38))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.41
	Felt.add(self, ring, Felt.material(Color("e2694f"), false), tile_center(RoomRules.TWIRL),
		Vector3(1, 0.3, 1))
	# Seams between the tiles, and a bolder one around the tail's reach.
	var seams: Array[Transform3D] = []
	for line in range(1, 4):
		for i in 24:
			var along := -1.92 + i * 0.167
			seams.append(Transform3D(Basis.IDENTITY, Vector3(along, 0.004, line - 2.0)))
			seams.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(line - 2.0, 0.004, along)))
	_stitches(seams, Vector3(0.09, 0.012, 0.018), Color("fffaf0"))
	var reach: Array[Transform3D] = []
	for i in 18:
		var along := -1.9 + i * 0.165
		reach.append(Transform3D(Basis.IDENTITY, Vector3(along, 0.012, 1.0)))
		reach.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1.0, 0.012, along)))
	_stitches(reach, Vector3(0.11, 0.03, 0.045), Color("e2694f"))


func _build_walls() -> void:
	var stripes := [Felt.material(Color("7fc1bd"), false), Felt.material(Color("93d0c8"), false)]
	var trim := Felt.material(Color("f8ecd6"), false)
	for i in 8:
		var along := -1.75 + i * 0.5
		var panel := Felt.box(Vector3(0.5, WALL_HEIGHT, 0.08))
		Felt.add(self, panel, stripes[i % 2], Vector3(along, WALL_HEIGHT / 2, -2.05))
		Felt.add(self, panel, stripes[i % 2], Vector3(2.05, WALL_HEIGHT / 2, along), Vector3.ONE, Vector3(0, 90, 0))
	Felt.add(self, Felt.box(Vector3(4.2, 0.09, 0.13)), trim, Vector3(0.03, WALL_HEIGHT, -2.05))
	Felt.add(self, Felt.box(Vector3(0.13, 0.09, 4.1)), trim, Vector3(2.05, WALL_HEIGHT, 0))
	Felt.add(self, Felt.box(Vector3(0.12, 0.2, 4.1)), trim, Vector3(-2.06, 0.04, 0))
	# Papel picado, on strings along both walls.
	var paper: Array[Material] = []
	for color: Color in [Color("e8788a"), Color("f2b63f"), Color("8a6bb8"), Color("5aa86a"), Color("e2694f")]:
		paper.append(Felt.material(color, false))
	for i in 9:
		var sag := 0.10 * (1.0 - pow((i - 4) / 4.0, 2.0))
		var flag := Felt.box(Vector3(0.33, 0.27, 0.015))
		Felt.add(self, flag, paper[i % 5], Vector3(-1.7 + i * 0.425, 1.1 - sag, -1.96),
			Vector3.ONE, Vector3(0, 0, (i - 4) * 2.0))
		Felt.add(self, flag, paper[(i + 2) % 5], Vector3(1.96, 1.1 - sag, -1.7 + i * 0.425),
			Vector3.ONE, Vector3((i - 4) * 2.0, 90, 0))


func _build_props() -> void:
	_spool(Vector3(-5.4, -0.3, -4.2), Color("e2694f"), 1.0)
	_spool(Vector3(-3.7, -0.3, -5.6), Color("8a6bb8"), 1.25)
	_spool(Vector3(4.6, -0.3, -4.4), Color("f2b63f"), 1.1)
	_spool(Vector3(-5.6, -0.3, 4.6), Color("58b3b0"), 0.9)
	for i in 3: # Yarn.
		var color: Color = [Color("e8788a"), Color("7fc1bd"), Color("f3c25a")][i]
		Felt.add(self, Felt.ball(1.0), Felt.material(color), [Vector3(1.2, 0.6, -5.4), Vector3(-7.2, 0.6, -1.0),
			Vector3(3.6, 0.5, 4.9)][i], Vector3.ONE * [1.0, 0.9, 0.75][i])
	for i in 6: # Coat buttons.
		var at: Vector3 = [Vector3(-3.0, -0.25, 4.0), Vector3(-1.9, -0.25, 4.6), Vector3(3.4, -0.25, 3.1),
			Vector3(-1.2, -0.25, -3.9), Vector3(5.8, -0.25, -1.0), Vector3(0.9, -0.25, 4.3)][i]
		var color: Color = [Color("d63f4c"), Color("f8ecd6"), Color("58b3b0"), Color("f2b63f"), Color("e8788a"), Color("8a6bb8")][i]
		var mat := Felt.material(color, false)
		Felt.add(self, Felt.tube(0.36, 0.36, 0.1), mat, at)
		var rim := TorusMesh.new()
		rim.inner_radius = 0.28
		rim.outer_radius = 0.4
		Felt.add(self, rim, mat, at + Vector3(0, 0.05, 0), Vector3(1, 0.7, 1))
		for k in 4:
			var angle := TAU * k / 4.0 + 0.4
			Felt.add(self, Felt.tube(0.045, 0.045, 0.02), Felt.material(color.darkened(0.65), false),
				at + Vector3(sin(angle) * 0.12, 0.06, cos(angle) * 0.12))


func _spool(at: Vector3, color: Color, size: float) -> void:
	var wood := Felt.material(Color("dcb98a"), false)
	Felt.add(self, Felt.tube(0.75, 0.75, 0.18), wood, at + Vector3(0, 0.09, 0) * size, Vector3.ONE * size)
	Felt.add(self, Felt.tube(0.6, 0.6, 1.3), Felt.material(color), at + Vector3(0, 0.83, 0) * size, Vector3.ONE * size)
	Felt.add(self, Felt.tube(0.75, 0.75, 0.18), wood, at + Vector3(0, 1.57, 0) * size, Vector3.ONE * size)


func _stitches(places: Array[Transform3D], size: Vector3, color: Color) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Felt.box(size)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = Felt.material(color, false)
	add_child(node)
