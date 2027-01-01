class_name Finery
extends RefCounted
## The cloth the birthday girls' gowns are made of, for the things around them:
## satin, net, gold sequins and ribbon. The shaders read a dye from the vertex
## color, meters of cloth from UV, and how open a spot is from UV2.y.

const GOLD := Color("dba02c")

static var _kinds := {}


static func cloth(kind: String) -> ShaderMaterial:
	if not _kinds.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % kind)
		if kind == "satin":
			mat.set_shader_parameter(&"fibers", Felt.fibers())
		_kinds[kind] = mat
	return _kinds[kind]


static func _add(parent: Node3D, tool: SurfaceTool, kind: String) -> MeshInstance3D:
	var node := Felt.add(parent, tool.commit(), cloth(kind))
	node.set_meta(&"loose", true) # Its colors and UVs would be lost in a merge.
	if kind != "satin":
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Points around a table's edge: a circle, or a rectangle with round corners.
static func edge(half: Vector2, corner: float, many: int) -> PackedVector2Array:
	var line := Curve2D.new()
	for i in 4:
		var way := Vector2([1, -1, -1, 1][i], [1, 1, -1, -1][i])
		for j in 9:
			line.add_point(way * (half - Vector2.ONE * corner) + Vector2.from_angle(PI / 2 * i + PI / 16 * j) * corner)
	line.add_point(line.get_point_position(0))
	line.bake_interval = 0.02
	var points := PackedVector2Array()
	for i in many:
		points.append(line.sample_baked(line.get_baked_length() * i / many))
	return points


## Cloth hanging from an edge in gathered folds. `flare` is how far the hem
## stands out, and `scallops` lifts it in swags between that many points.
static func skirt(parent: Node3D, kind: String, color: Color, around: PackedVector2Array, top: float, hem: float,
		flare: float, folds: int, depth: float, scallops := 0, lift := 0.0) -> MeshInstance3D:
	const ROWS := 5
	var dye := color.srgb_to_linear()
	var many := around.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := PackedFloat32Array([0.0])
	for i in many:
		along.append(along[i] + around[i].distance_to(around[(i + 1) % many]))
	for row in ROWS + 1:
		var t := float(row) / ROWS
		for i in many + 1:
			var at := _hanging(around, i, t, top, hem, flare, folds, depth, scallops, lift)
			# The valleys of the folds are darker than the ridges.
			var ridge := 0.5 + 0.5 * cos(TAU * folds * i / many)
			tool.set_color(Color(dye, 0.68 if kind == "tulle" else 0.35))
			tool.set_uv(Vector2(along[i] * (.42 if kind == "tulle" else 1.0), t * (top - hem)))
			tool.set_uv2(Vector2(t if kind == "tulle" else 0.0, lerpf(1.0, 0.36 + 0.64 * ridge, t)))
			tool.add_vertex(at)
			if row and i:
				var k := row * (many + 1) + i
				for index: int in [k - many - 2, k - 1, k - many - 1, k - many - 1, k - 1, k]:
					tool.add_index(index)
	tool.generate_normals()
	return _add(parent, tool, kind)


static func _hanging(around: PackedVector2Array, i: int, t: float, top: float, hem: float, flare: float, folds: int,
		depth: float, scallops: int, lift: float) -> Vector3:
	var many := around.size()
	var here := around[i % many]
	var way := (around[(i + 1) % many] - around[posmod(i - 1, many)]).orthogonal().normalized()
	if way.dot(here) < 0:
		way = -way
	var part := float(i % many) / many
	var wave := TAU * folds * part + .33 * sin(TAU * 3 * part + t)
	var out := flare * sin(t * PI / 2) + depth * t * cos(wave) + 0.004
	var low := hem + (lift * absf(cos(PI * scallops * part)) if scallops else 0.0)
	return Vector3(here.x + way.x * out, lerpf(top, low, t), here.y + way.y * out)


## Sequins along the hem of the same skirt.
static func hem_sequins(parent: Node3D, around: PackedVector2Array, top: float, hem: float, flare: float, folds: int,
		depth: float, scallops := 0, lift := 0.0, every := 2, size := 0.011) -> void:
	var places: Array[Vector3] = []
	for i in range(0, around.size(), every):
		places.append(_hanging(around, i, 0.93, top, hem, flare + 0.008, folds, depth, scallops, lift))
	sequins(parent, places, size)


static func sequins(parent: Node3D, places: Array[Vector3], size := 0.011, color := GOLD) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 1.5
	ball.radial_segments = 6
	ball.rings = 2
	var arrays := ball.get_mesh_arrays()
	var dye := color.srgb_to_linear()
	var start := 0
	for at in places:
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			tool.set_color(dye)
			tool.set_uv2(Vector2(0, 1))
			tool.set_normal(arrays[Mesh.ARRAY_NORMAL][i])
			tool.add_vertex(arrays[Mesh.ARRAY_VERTEX][i] + at)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.add_index(start + index)
		start += arrays[Mesh.ARRAY_VERTEX].size()
	_add(parent, tool, "gilded")


## A satin ribbon through some points, lying across `flat`. It is gathered to a
## third of its width at the knot, where x is 0.
static func _ribbon(tool: SurfaceTool, points: PackedVector3Array, wide: float, flat: Vector3, dye: Color, start: int) -> int:
	var long := 0.0
	for i in points.size():
		if i:
			long += points[i].distance_to(points[i - 1])
		for j in 2:
			tool.set_color(Color(dye, 0.6))
			tool.set_uv(Vector2(long, j))
			tool.set_uv2(Vector2(1, 1))
			tool.add_vertex(points[i] + flat * wide * lerpf(0.33, 1.0, minf(absf(points[i].x) * 2.2, 1.0)) * (j - 0.5))
			if i and j:
				var k := start + i * 2 + 1
				for index: int in [k - 3, k - 2, k - 1, k - 2, k, k - 1]:
					tool.add_index(index)
	return start + points.size() * 2


## Two round loops, two tails and a bead, facing +Z.
static func bow(parent: Node3D, at: Vector3, size: float, color: Color, turned := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation_degrees = turned
	node.scale = Vector3.ONE * size
	parent.add_child(node)
	var dye := color.srgb_to_linear()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var used := 0
	for side: int in [-1, 1]:
		var loop := PackedVector3Array()
		for i in 15:
			var a := TAU * i / 14.0
			loop.append(Vector3(side * (0.5 - 0.5 * cos(a)), 0.2 * (0.5 - 0.5 * cos(a)), 0.05 + 0.24 * sin(a) * (0.35 + 0.65 * (0.5 - 0.5 * cos(a)))))
		used = _ribbon(tool, loop, 0.67, Vector3(-0.2 * side, 1, 0).normalized(), dye, used)
		var tail := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			tail.append(Vector3(side * (0.06 + 0.42 * t), -0.1 - 0.95 * t, 0.06 + 0.07 * sin(t * 5.0)))
		used = _ribbon(tool, tail, 0.3, Vector3(1, 0.3 * side, 0).normalized(), dye, used)
	tool.generate_normals()
	_add(node, tool, "satin")
	sequins(node, [Vector3(0, 0.02, 0.13)], 0.145)
	return node
