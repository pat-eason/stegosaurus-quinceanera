class_name PlaySet
extends Node3D
## The toy room itself, sitting on a craft table among oversized sewing things.
## The big props sell the scale, and the tilt-shift blurs them.

const WALL_HEIGHT := 1.35
const CREAM := Color("e8d3af")
const PINK := Color("d98799")
const CORAL := Color("dc5f45")
const GOLD := Color("e2a236")
const TEAL := Color("4fa7a3")
const LILAC := Color("9272bd")


static func tile_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - 1.5, 0, cell.y - 1.5)


static func tile_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x + 2.0), floori(point.z + 2.0))


func _ready() -> void:
	_build_table()
	_build_floor()
	_build_walls()
	_build_window()
	_build_party()
	_build_props()
	Felt.merge(self)


func _build_table() -> void:
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://shaders/wood.gdshader")
	wood.set_shader_parameter(&"fibers", Felt.fibers())
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	Felt.add(self, plane, wood, Vector3(0, -0.3, 0))


## Plain, dotted, checked and plain again: the two pairs of floor fabrics.
func _floor_fabrics() -> Array[Material]:
	return [
		Felt.material(PINK, false),
		Felt.patterned(Felt.Pattern.DOTS, CREAM, Color("ecc9a4"), 7.0),
		Felt.patterned(Felt.Pattern.GINGHAM, Color("e3a0ab"), Color("cf7a8d"), 6.0),
		Felt.material(CREAM, false),
	]


## The paper on the upper wall and the panel below it.
func _wall_fabrics() -> Array[Material]:
	return [
		Felt.patterned(Felt.Pattern.FLORAL, Color("7fb8b0"), Color("93c7bd"), 3.4, false, Color("a5d2c8")),
		Felt.patterned(Felt.Pattern.STRIPES, Color("4f9691"), Color("5ca39c"), 4.0),
	]


func _build_floor() -> void:
	# A layered cardboard base under a patchwork quilt.
	var card := Felt.material(Color("bd8d5c"), false)
	var card_light := Felt.material(Color("dcb585"), false)
	Felt.add(self, Felt.box(Vector3(4.44, 0.10, 4.44)), card, Vector3(0, -0.25, 0))
	Felt.add(self, Felt.box(Vector3(4.34, 0.12, 4.34)), card_light, Vector3(0, -0.14, 0))
	# Quiet fabrics, so the guests stay the busiest thing in the room.
	var squares := _floor_fabrics()
	var gold := Felt.material(GOLD, false)
	var tile := _cushion(0.985, 0.05)
	for row in RoomRules.SIZE:
		for column in RoomRules.SIZE:
			var cell := Vector2i(column, row)
			var odd := (row + column) % 2
			var mat: Material = gold if cell in RoomRules.PATH else squares[odd + (2 if (row / 2 + column / 2) % 2 == 0 else 0)] if odd == 1 else squares[0 if (row + column * 3) % 4 == 0 else 2]
			Felt.add(self, tile, mat, tile_center(cell) - Vector3(0, 0.05, 0))
	# The gold carpet runs over the front edge, with a fringe.
	Felt.add(self, Felt.box(Vector3(0.96, 0.04, 0.46)), gold, Vector3(-0.5, -0.045, 2.2), Vector3.ONE, Vector3(9, 0, 0))
	var fringe: Array[Transform3D] = []
	for i in 19:
		fringe.append(Transform3D(Basis(Vector3.UP, PI / 2 + sin(i * 2.3) * 0.15), Vector3(-0.95 + i * 0.05, -0.085, 2.48)))
	Felt.stitches(self, fringe, Vector3(0.13, 0.028, 0.028), CREAM)

	# Estela's spot: a crocheted doily.
	var spot := tile_center(RoomRules.TWIRL) + Vector3(0, 0.004, 0)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.012), Vector2(0.30, 0.012), Vector2(0.38, 0.010), Vector2(0.40, 0.0)], 14, 0.022), Felt.material(CORAL, false), spot)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.018), Vector2(0.26, 0.018), Vector2(0.29, 0.012)], 14, 0.012), Felt.material(Color("f8c65a"), false), spot)
	Felt.stitch_ring(self, spot + Vector3(0, 0.02, 0), 0.23, 22, Vector3(0.04, 0.014, 0.014))

	# Seams between the tiles, and a bolder one around the tail's reach.
	var seams: Array[Transform3D] = []
	for line in range(1, 4):
		for i in 30:
			var along := -1.94 + i * 0.134
			seams.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(along, 0.004, line - 2.0)))
			seams.append(Transform3D(Basis.IDENTITY, Vector3(line - 2.0, 0.004, along)))
	Felt.stitches(self, seams, Vector3(0.085, 0.017, 0.017))
	var reach: Array[Transform3D] = []
	for i in 16:
		var along := -1.89 + i * 0.187
		reach.append(Transform3D(Basis.IDENTITY, Vector3(along, 0.022, 1.0)))
		reach.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1.0, 0.022, along)))
	Felt.stitches(self, reach, Vector3(0.125, 0.026, 0.042), Color("c24a33"))
	var edge: Array[Transform3D] = []
	for i in 34:
		var along := -1.98 + i * 0.12
		edge.append(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(along, -0.03, 2.01)))
	Felt.stitches(self, edge, Vector3(0.09, 0.02, 0.02))


## A tile with a soft, rounded top edge.
func _cushion(size: float, tall: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 14
	for z in STEPS + 1:
		for x in STEPS + 1:
			var at := Vector2(x, z) / STEPS * 2.0 - Vector2.ONE
			# Bunch the points toward the edges, where the curve is.
			at = Vector2(sin(at.x * PI / 2), sin(at.y * PI / 2))
			var edge := minf(1.0 - absf(at.x), 1.0 - absf(at.y))
			var puff := sqrt(clampf(edge / 0.07, 0.0, 1.0))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(at.x * size / 2, tall * puff, at.y * size / 2))
	for z in STEPS:
		for x in STEPS:
			var i := z * (STEPS + 1) + x
			for corner: int in [i, i + 1, i + STEPS + 1, i + 1, i + STEPS + 2, i + STEPS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## Runs the same pieces along the back wall and the right wall.
func _both_walls(build: Callable) -> void:
	var back := Node3D.new()
	back.position = Vector3(0, 0, -2.0)
	add_child(back)
	build.call(back, 0)
	var right := Node3D.new()
	right.position = Vector3(2.0, 0, 0)
	right.rotation.y = -PI / 2
	add_child(right)
	build.call(right, 1)


func _build_walls() -> void:
	var fabrics := _wall_fabrics()
	var paper := fabrics[0]
	var panel := fabrics[1]
	var trim := Felt.material(CREAM, false)
	var card := Felt.material(Color("bd8d5c"), false)
	_both_walls(func(wall: Node3D, _which: int) -> void:
		Felt.add(wall, Felt.box(Vector3(4.12, WALL_HEIGHT + 0.12, 0.05)), card, Vector3(0, WALL_HEIGHT / 2 - 0.08, -0.11))
		Felt.add(wall, Felt.box(Vector3(4.04, WALL_HEIGHT, 0.08)), paper, Vector3(0, WALL_HEIGHT / 2, -0.06))
		Felt.add(wall, Felt.box(Vector3(4.04, 0.42, 0.10)), panel, Vector3(0, 0.21, -0.04))
		Felt.add(wall, Felt.pill(0.03, 4.06), trim, Vector3(0, 0.43, 0.01), Vector3.ONE, Vector3(0, 0, 90))
		Felt.add(wall, Felt.pill(0.062, 4.2), trim, Vector3(0, WALL_HEIGHT, -0.06), Vector3(1, 1, 1.1), Vector3(0, 0, 90))
		Felt.add(wall, Felt.box(Vector3(4.0, 0.09, 0.13)), trim, Vector3(0, 0.045, -0.03))
		# Blanket stitch over the top edge, running stitch along the rail.
		var over: Array[Transform3D] = []
		for i in 40:
			over.append(Transform3D(Basis(Vector3.BACK, PI / 2 + 0.25), Vector3(-1.98 + i * 0.1015, WALL_HEIGHT + 0.005, 0.008)))
		Felt.stitches(wall, over, Vector3(0.10, 0.02, 0.02), CORAL)
		var along: Array[Transform3D] = []
		for i in 30:
			along.append(Transform3D(Basis.IDENTITY, Vector3(-1.94 + i * 0.134, 0.36, 0.014)))
		Felt.stitches(wall, along, Vector3(0.08, 0.018, 0.018)))
	Felt.add(self, Felt.pill(0.07, 4.1), trim, Vector3(-2.05, 0.03, 0), Vector3.ONE, Vector3(90, 0, 0))


func _build_window() -> void:
	# Afternoon sky on the back wall, between gingham curtains.
	var window := Node3D.new()
	window.position = Vector3(-0.5, 0.80, -1.97)
	add_child(window)
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color("ffe9b0")
	sky.emission_enabled = true
	sky.emission = Color("ffd98a")
	sky.emission_energy_multiplier = 0.35
	var frame := Felt.material(CREAM, false)
	Felt.add(window, Felt.box(Vector3(0.78, 0.62, 0.02)), sky)
	for side: int in [-1, 1]:
		Felt.add(window, Felt.pill(0.03, 0.70), frame, Vector3(0.40 * side, 0, 0.02))
		Felt.add(window, Felt.pill(0.03, 0.84), frame, Vector3(0, 0.32 * side, 0.02), Vector3.ONE, Vector3(0, 0, 90))
		var curtain := Felt.lathe([Vector2(0.09, 0.36), Vector2(0.13, 0.10), Vector2(0.055, -0.08), Vector2(0.12, -0.36)], 6, 0.022)
		Felt.add(window, curtain, Felt.patterned(Felt.Pattern.GINGHAM, Color("fff3d8"), GOLD, 11.0), Vector3(0.40 * side, 0.0, 0.05), Vector3(1.1, 1, 0.5))
		Felt.add(window, Felt.ball(0.035), Felt.material(CORAL, false), Vector3(0.40 * side, -0.08, 0.09), Vector3(1.8, 1, 1))
	Felt.add(window, Felt.pill(0.018, 0.66), frame, Vector3(0, 0, 0.02))
	Felt.add(window, Felt.pill(0.018, 0.76), frame, Vector3(0, 0, 0.02), Vector3.ONE, Vector3(0, 0, 90))
	Felt.add(window, Felt.pill(0.022, 1.12), Felt.material(Color("a86b3f"), false), Vector3(0, 0.38, 0.06), Vector3.ONE, Vector3(0, 0, 90))

	_medallion()
	# An embroidery hoop on the side wall.
	for hoop: Array in [[Vector3(1.955, 0.74, 1.35), -PI / 2, LILAC]]:
		var node := Node3D.new()
		node.position = hoop[0]
		node.rotation.y = hoop[1]
		add_child(node)
		Felt.add(node, Felt.tube(0.19, 0.19, 0.02), Felt.material(Color("fff3dc"), false), Vector3.ZERO, Vector3.ONE, Vector3(90, 0, 0))
		var ring := Felt.hoop(0.185, 0.22)
		Felt.add(node, ring, Felt.material(Color("b9783f"), false), Vector3(0, 0, 0.01), Vector3.ONE, Vector3(90, 0, 0))
		_flower(node, Vector3(0, 0.02, 0.02), 0.075, hoop[2])
		for side: int in [-1, 1]:
			Felt.add(node, Felt.leaf(0.028, 0.10, 0.012), Felt.material(Color("6f9a55"), false), Vector3(0, -0.06, 0.02), Vector3.ONE, Vector3(0, 90, 180 + 55 * side))


## An embroidered XV, for the fifteenth birthday.
func _medallion() -> void:
	var node := Node3D.new()
	node.position = Vector3(1.05, 0.76, -1.95)
	add_child(node)
	Felt.add(node, Felt.lathe([Vector2(0.0, 0.02), Vector2(0.24, 0.02), Vector2(0.29, 0.0)], 14, 0.018), Felt.material(Color("c84462"), false), Vector3.ZERO, Vector3.ONE, Vector3(90, 0, 0))
	Felt.add(node, Felt.tube(0.20, 0.20, 0.02), Felt.material(Color("f3e3c4"), false), Vector3(0, 0, 0.02), Vector3.ONE, Vector3(90, 0, 0))
	Felt.add(node, Felt.hoop(0.19, 0.225), Felt.shiny(GOLD), Vector3(0, 0, 0.025), Vector3.ONE, Vector3(90, 0, 0))
	var number := TextMesh.new()
	number.text = "XV"
	number.font_size = 40
	number.pixel_size = 0.0052
	number.depth = 0.03
	Felt.add(node, number, Felt.material(Color("c84462"), false), Vector3(0, 0, 0.04))


func _build_party() -> void:
	_build_garland()
	_build_balloons()


## Tissue paper for one flag of the garland.
func _flag_paper(color: Color) -> Material:
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://shaders/papel_picado.gdshader")
	paper.set_shader_parameter(&"color", color)
	return paper


func _build_garland() -> void:
	# Papel picado on a sagging string along both walls.
	var string := Felt.material(CREAM, false)
	var colors := [Color("e2557c"), GOLD, LILAC, Color("5aa86a"), CORAL, TEAL]
	var papers: Array[Material] = []
	for color: Color in colors:
		papers.append(_flag_paper(color))
	var flag := PlaneMesh.new()
	flag.orientation = PlaneMesh.FACE_Z
	flag.size = Vector2(0.40, 0.31)
	flag.subdivide_depth = 3
	_both_walls(func(wall: Node3D, which: int) -> void:
		var last := Vector3.INF
		for i in 10:
			var x := -1.96 + i * 0.4356
			var here := Vector3(x, 1.27 - 0.09 * (1.0 - pow((i - 4.5) / 4.5, 2.0)), 0.13)
			if last != Vector3.INF:
				var middle := (here + last) / 2
				Felt.add(wall, Felt.pill(0.008, here.distance_to(last) + 0.01), string, middle, Vector3.ONE,
					Vector3(0, 0, 90 + rad_to_deg(atan2(here.y - last.y, here.x - last.x))))
				Felt.add(wall, flag, papers[(i + which * 2) % 6], middle - Vector3(0, 0.155, 0), Vector3.ONE,
					Vector3(0, 0, rad_to_deg(atan2(here.y - last.y, here.x - last.x))))
			last = here)


func _build_balloons() -> void:
	var string := Felt.material(CREAM, false)
	# A balloon bunch tied behind the left corner.
	var balloons := Node3D.new()
	balloons.position = Vector3(-2.35, 0, -1.8)
	add_child(balloons)
	for i in 4:
		var at: Vector3 = [Vector3(0, 1.55, 0), Vector3(-0.32, 1.25, 0.12), Vector3(0.20, 1.2, 0.28), Vector3(-0.12, 0.98, 0.38)][i]
		var color: Color = [CORAL, GOLD, PINK, LILAC][i]
		var mat := Felt.patterned(Felt.Pattern.DOTS, color, CREAM, 5.0) if i % 2 == 0 else Felt.material(color)
		Felt.add(balloons, Felt.ball(0.24), mat, at, Vector3(1, 1.15, 1))
		Felt.add(balloons, Felt.tube(0.05, 0.01, 0.06), Felt.material(color, false), at - Vector3(0, 0.29, 0))
		var foot := Vector3(-0.05, -0.28, 0.1)
		var knot := at - Vector3(0, 0.3, 0)
		var string_node := Felt.add(balloons, Felt.pill(0.008, knot.distance_to(foot)), string, (knot + foot) / 2)
		string_node.quaternion = Quaternion(Vector3.UP, (knot - foot).normalized())
	# Marigolds in pots, just outside the walls where they can't block a tile.
	for pot: Array in [[Vector3(-2.45, -0.3, 1.55), 1.0], [Vector3(-2.40, -0.3, 0.75), 0.8]]:
		_marigolds(pot[0], pot[1])


func _marigolds(at: Vector3, size: float) -> void:
	var pot := Node3D.new()
	pot.position = at
	pot.scale = Vector3.ONE * size
	add_child(pot)
	Felt.add(pot, Felt.lathe([Vector2(0.0, 0.24), Vector2(0.17, 0.24), Vector2(0.19, 0.27), Vector2(0.2, 0.21), Vector2(0.165, 0.19), Vector2(0.12, 0.0)]), Felt.material(Color("c8643f"), false))
	Felt.stitch_ring(pot, Vector3(0, 0.12, 0), 0.152, 18, Vector3(0.035, 0.013, 0.013))
	for i in 5:
		var angle := TAU * i / 5
		var out := 0.0 if i == 4 else 0.12
		var head := Vector3(sin(angle) * out, 0.42 + (0.08 if i == 4 else 0.02 * i), cos(angle) * out)
		var mat := Felt.material([GOLD, CORAL][i % 2], false)
		for layer in 3:
			Felt.add(pot, Felt.lathe([Vector2(0.0, 0.03), Vector2(0.05, 0.02), Vector2(0.085, 0.0)], 9, 0.016), mat,
				head + Vector3(0, layer * 0.024, 0), Vector3.ONE * (1.0 - layer * 0.25), Vector3(0, layer * 20, 0))
		Felt.add(pot, Felt.leaf(0.045, 0.2, 0.012), Felt.material(Color("6f9a55"), false), Vector3(0, 0.24, 0), Vector3.ONE, Vector3(48, rad_to_deg(angle) + 30, 0))


func _flower(parent: Node3D, at: Vector3, size: float, color: Color) -> void:
	var mat := Felt.material(color, false)
	for i in 6:
		var angle := TAU * i / 6
		Felt.add(parent, Felt.ball(size * 0.5), mat, at + Vector3(sin(angle), cos(angle), 0) * size * 0.62, Vector3(1, 1, 0.3))
	Felt.button(parent, at + Vector3(0, 0, size * 0.12), Vector3(90, 0, 0), size * 0.38, GOLD)


func _build_props() -> void:
	_spool(Vector3(-5.4, -0.3, -4.2), CORAL, 1.0)
	_spool(Vector3(-3.7, -0.3, -5.6), LILAC, 1.25)
	_spool(Vector3(4.6, -0.3, -4.4), GOLD, 1.1)
	_spool(Vector3(-5.6, -0.3, 4.6), TEAL, 0.9)
	_yarn(Vector3(1.2, 0.65, -5.4), 1.0, PINK, true)
	_yarn(Vector3(-7.2, 0.6, -1.0), 0.9, TEAL, false)
	_yarn(Vector3(3.6, 0.4, 4.9), 0.75, GOLD, false)
	_pincushion(Vector3(4.1, -0.3, -0.9))
	_tape_measure()
	_swatches(Vector3(-4.6, -0.3, 1.9))
	for spec: Array in [[Vector3(-3.0, -0.25, 4.0), CORAL], [Vector3(-1.9, -0.25, 4.6), CREAM], [Vector3(3.4, -0.25, 3.1), TEAL],
			[Vector3(-1.2, -0.25, -3.9), GOLD], [Vector3(5.8, -0.25, -1.0), PINK], [Vector3(0.9, -0.25, 4.3), LILAC]]:
		Felt.button(self, spec[0], Vector3(0, spec[0].x * 50, 0), 0.4, spec[1])
		Felt.contact_shadow(self, 0.6, spec[0] + Vector3(0, -0.055, 0))


func _spool(at: Vector3, color: Color, size: float) -> void:
	var spool := Node3D.new()
	spool.position = at
	spool.scale = Vector3.ONE * size
	add_child(spool)
	Felt.contact_shadow(spool, 1.2)
	var wood := Felt.material(Color("d9ad74"), false)
	var disc := Felt.lathe([Vector2(0.0, 0.18), Vector2(0.18, 0.18), Vector2(0.68, 0.18), Vector2(0.77, 0.13), Vector2(0.77, 0.05), Vector2(0.70, 0.0)], 0, 0.0, 36)
	Felt.add(spool, disc, wood)
	Felt.add(spool, disc, wood, Vector3(0, 1.48, 0))
	Felt.add(spool, Felt.tube(0.16, 0.16, 0.02), Felt.material(Color("6b4426"), false), Vector3(0, 1.665, 0))
	var wound := Felt.patterned(Felt.Pattern.THREAD, color, color, 15.0)
	Felt.add(spool, Felt.lathe([Vector2(0.50, 1.50), Vector2(0.60, 1.38), Vector2(0.63, 0.84), Vector2(0.60, 0.30), Vector2(0.50, 0.16)], 0, 0.0, 36), wound)


func _yarn(at: Vector3, size: float, color: Color, needles: bool) -> void:
	Felt.contact_shadow(self, size * 1.1, Vector3(at.x, -0.3, at.z))
	var yarn := Felt.patterned(Felt.Pattern.YARN, color, color, 34.0)
	Felt.add(self, Felt.ball(size), yarn, at, Vector3(1, 0.93, 1), Vector3(20, 35, 10)).set_meta(&"loose", true)
	# A few strands standing proud of the ball.
	for i in 5:
		var loop := Felt.hoop(size * 0.965, size * 1.035)
		Felt.add(self, loop, Felt.material(color.lightened(0.08), false), at, Vector3.ONE, Vector3(i * 37, i * 61, i * 23))
	if needles:
		for side: int in [-1, 1]:
			var needle := Felt.add(self, Felt.pill(0.045, 2.9), Felt.material(Color("c98a4b"), false), at + Vector3(0.1 * side, 0.7, 0), Vector3.ONE, Vector3(12, 0, 38 * side))
			Felt.add(needle, Felt.ball(0.12), Felt.material(CORAL, false), Vector3(0, 1.45, 0))


func _pincushion(at: Vector3) -> void:
	var cushion := Node3D.new()
	cushion.position = at
	add_child(cushion)
	Felt.contact_shadow(cushion, 0.85)
	var red := Felt.material(Color("cf3f3f"))
	for i in 6: # Six stuffed segments make the tomato.
		var angle := TAU * i / 6
		Felt.add(cushion, Felt.ball(0.36), red, Vector3(sin(angle) * 0.22, 0.32, cos(angle) * 0.22), Vector3(1, 0.88, 1))
	for i in 5:
		Felt.add(cushion, Felt.leaf(0.07, 0.36, 0.02), Felt.material(Color("5f8f4d"), false), Vector3(0, 0.62, 0), Vector3.ONE, Vector3(82, i * 72, 0))
	for i in 6:
		var angle := TAU * i / 6 + 0.4
		var lean := Vector3(sin(angle) * 0.55, 1.0, cos(angle) * 0.55).normalized()
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color("c9ccd4")
		steel.roughness = 0.3
		var pin := Felt.add(cushion, Felt.tube(0.012, 0.012, 0.42), steel, Vector3(0, 0.40, 0) + lean * 0.45)
		pin.quaternion = Quaternion(Vector3.UP, lean)
		Felt.add(pin, Felt.ball(0.055), Felt.material([GOLD, TEAL, CREAM][i % 3], false), Vector3(0, 0.23, 0))


## A yellow tape measure wandering across the front of the table.
func _tape_measure() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 60
	var along := 0.0
	var last := Vector3.INF
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var here := Vector3(lerpf(-7.5, 7.5, t), -0.285, 3.75 + sin(t * 9.0) * 0.32)
		if last != Vector3.INF:
			along += here.distance_to(last)
		var ahead := Vector3(15.0, 0, cos(t * 9.0) * 2.88).normalized()
		var side := Vector3(-ahead.z, 0, ahead.x)
		last = here
		for edge: int in [-1, 1]:
			tool.set_uv(Vector2(along, 0.5 + edge * 0.5))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(here + side * edge * 0.17)
	for i in STEPS:
		var k := i * 2
		for corner: int in [k, k + 2, k + 1, k + 1, k + 2, k + 3]:
			tool.add_index(corner)
	var ribbon := ShaderMaterial.new()
	ribbon.shader = preload("res://shaders/tape_measure.gdshader")
	Felt.add(self, tool.commit(), ribbon)


## A stack of fabric scraps with zigzag edges.
func _swatches(at: Vector3) -> void:
	var fabrics := [
		Felt.patterned(Felt.Pattern.GINGHAM, CREAM, CORAL, 4.0), Felt.material(TEAL, false),
		Felt.patterned(Felt.Pattern.FLORAL, CREAM, Color("e0578a"), 3.0), Felt.patterned(Felt.Pattern.DOTS, LILAC, CREAM, 4.0),
	]
	Felt.contact_shadow(self, 1.15, at)
	for i in 4:
		Felt.add(self, _pinked(1.25), fabrics[i], at + Vector3(sin(i * 2.1) * 0.1, 0.03 + i * 0.05, cos(i * 1.7) * 0.1), Vector3.ONE, Vector3(0, i * 17 - 20, 0))


func _pinked(size: float) -> ArrayMesh:
	const TEETH := 12
	var outline: Array[Vector3] = []
	for side in 4:
		var turn := Basis(Vector3.UP, -PI / 2 * side)
		for i in TEETH * 2:
			outline.append(turn * Vector3((i / (TEETH * 2.0) - 0.5) * size, 0, -size / 2 + (0.05 if i % 2 else 0.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var down := Vector3(0, -0.045, 0)
		for point: Vector3 in [Vector3.ZERO, a, b, a, a + down, b, b, a + down, b + down]:
			tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()
