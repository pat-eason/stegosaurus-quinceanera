class_name PlaySet
extends Node3D
## The toy room itself, sitting on a craft table among oversized sewing things.
## The big props sell the scale, and the tilt-shift blurs them.

const BASE_SIZE := 4.44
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
	_simplify_stitches()
	Felt.merge(self)
	for child in get_children():
		if child.is_in_group(&"pincushion"):
			child.visible = true
			Felt.merge(child)


## Keep Felt's stitch placement and batching. At this scale two rings of
## vertices are enough to round off each of the hundreds of little threads.
func _simplify_stitches() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 5
	for tip: Vector3 in [Vector3.UP, Vector3.DOWN]:
		tool.set_normal(tip)
		tool.add_vertex(tip)
	for i in SIDES:
		var angle := TAU * i / SIDES
		var radial := Vector3(sin(angle), 0, cos(angle))
		for side: int in [1, -1]:
			tool.set_normal((radial + Vector3.UP * side * 0.25).normalized())
			tool.add_vertex(radial * 0.5 + Vector3.UP * side * 0.68)
	for i in SIDES:
		var a := 2 + 2 * i
		var b := 2 + 2 * ((i + 1) % SIDES)
		for index: int in [0, b, a, a, b, a + 1, b, b + 1, a + 1, a + 1, b + 1, 1]:
			tool.add_index(index)
	var thread := tool.commit()
	for batch: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		if batch.has_meta(&"loose") and batch.multimesh.mesh is CapsuleMesh:
			batch.multimesh.mesh = thread


func _build_table() -> void:
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://shaders/wood.gdshader")
	wood.set_shader_parameter(&"fibers", Felt.fibers())
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	Felt.add(self, plane, wood, Vector3(0, -0.3, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A single length of scalloped felt under the waiting guests.
func _waiting_mat() -> void:
	var mat := Node3D.new()
	mat.position = Vector3(-3.18, -0.28, 0.075)
	add_child(mat)
	var outline: Array[Vector3] = []
	var hem: Array[Transform3D] = []
	for side in 4:
		var turn := Basis(Vector3.UP, -PI / 2 * side)
		var across := 1.08 if side % 2 == 0 else 4.6
		var depth := 2.3 if side % 2 == 0 else 0.54
		var lobes := 5 if side % 2 == 0 else 20
		for i in lobes * 6:
			var t := float(i) / (lobes * 6)
			var scallop := sin(PI * (i % 6) / 6.0) * 0.045
			outline.append(turn * Vector3((t - 0.5) * across, 0, -depth - scallop))
		for i in range(1, lobes * 2):
			var t := float(i) / (lobes * 2)
			hem.append(Transform3D(turn, turn * Vector3((t - 0.5) * across, 0.002, -depth + 0.055)))
	# Overlap small shadows to follow the runner without shading the whole table.
	for i in 6:
		Felt.contact_shadow(mat, 0.79, Vector3(0, -0.03, (i - 2.5) * 0.72))
	var linen := Felt.patterned(Felt.Pattern.GINGHAM, Color("567979"), Color("6e8c87"), 6.0)
	Felt.add(mat, _scrap(outline, 0.02), linen)
	Felt.stitches(mat, hem, Vector3(0.068, 0.013, 0.014), CREAM)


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


## The table stays between activities, so the shadow travels with the box.
func _base_shadow() -> void:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.24, 1.0])
	fade.colors = PackedColorArray([Color("431a13ac"), Color("431a1340"), Color("431a1300")])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	ramp.width = 32
	var shadow := StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.albedo_texture = ramp
	shadow.texture_repeat = false
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var turn := Basis(Vector3.UP, -PI / 2 * side)
		for corner: Vector2 in [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 0),
				Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			var half := BASE_SIZE / 2 + 0.3 * corner.y
			tool.set_uv(Vector2(corner.y, 0.5))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(turn * Vector3(corner.x * half, -0.296, -half))
	Felt.add(self, tool.commit(), shadow).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_floor() -> void:
	_base_shadow()
	# A layered cardboard base under a patchwork quilt.
	var card := Felt.material(Color("a36845"), false)
	var card_light := Felt.material(Color("dcb585"), false)
	Felt.add(self, Felt.box(Vector3(BASE_SIZE, 0.10, BASE_SIZE)), card, Vector3(0, -0.25, 0))
	Felt.add(self, Felt.box(Vector3(4.34, 0.12, 4.34)), card_light, Vector3(0, -0.14, 0))
	Felt.add(self, Felt.box(Vector3(4.02, 0.04, 4.02)), card, Vector3(0, -0.064, 0))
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
	_carpet(gold)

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
	Felt.stitches(self, reach, Vector3(0.135, 0.03, 0.05), Color("b9392c"))
	var edge: Array[Transform3D] = []
	for i in 34:
		var along := -1.98 + i * 0.12
		if absf(along + 0.5) > 0.49:
			edge.append(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(along, -0.03, 2.01)))
	Felt.stitches(self, edge, Vector3(0.09, 0.02, 0.02))


## A strip of the gold carpet falling over the lip of the box.
func _carpet(gold: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector2] = [Vector2(1.95, -0.004), Vector2(2.08, 0), Vector2(2.18, -0.02),
		Vector2(2.23, -0.07), Vector2(2.27, -0.20), Vector2(2.33, -0.27), Vector2(2.42, -0.28)]
	for i in profile.size():
		var point := profile[i]
		for side: int in [-1, 1]:
			tool.add_vertex(Vector3(-0.5 + side * 0.48, point.y, point.x))
		if i > 0:
			var k := i * 2
			for corner: int in [k - 2, k - 1, k, k, k - 1, k + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	Felt.add(self, tool.commit(), gold)
	var fringe: Array[Transform3D] = []
	for i in 19:
		fringe.append(Transform3D(Basis(Vector3.UP, PI / 2 + sin(i * 2.3) * 0.15), Vector3(-0.95 + i * 0.05, -0.285, 2.47)))
	Felt.stitches(self, fringe, Vector3(0.13, 0.028, 0.028), CREAM)


## A tile with a soft, rounded top edge.
func _cushion(size: float, tall: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Retain the rounded edge samples and span the flat middle in one step.
	const SAMPLES := [-1.0, -0.98, -0.93, -0.84, -0.70, 0.70, 0.84, 0.93, 0.98, 1.0]
	var steps := SAMPLES.size() - 1
	for z in steps + 1:
		for x in steps + 1:
			var at := Vector2(SAMPLES[x], SAMPLES[z])
			var edge := minf(1.0 - absf(at.x), 1.0 - absf(at.y))
			var in_from := clampf(1.0 - edge / 0.30, 0.0, 1.0)
			var puff := sqrt(1.0 - in_from * in_from) # Stuffed, so it swells up from the seams.
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(at.x * size / 2, tall * puff, at.y * size / 2))
	for z in steps:
		for x in steps:
			var i := z * (steps + 1) + x
			for corner: int in [i, i + 1, i + steps + 1, i + 1, i + steps + 2, i + steps + 1]:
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
	node.position = Vector3(1.05, 0.735, -1.95)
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
	paper.set_shader_parameter(&"color", Color("278984") if color == TEAL else color)
	paper.set_shader_parameter(&"hearts", color == Color("e2557c") or color == CORAL)
	return paper


func _build_garland() -> void:
	# Papel picado on a sagging string along both walls.
	var string := Felt.material(CREAM, false)
	var colors := [Color("e2557c"), GOLD, LILAC, Color("5aa86a"), CORAL, TEAL]
	var papers: Array[Material] = []
	for color: Color in colors:
		papers.append(_flag_paper(color))
	var cord := _cord(0.009)
	var flag := PlaneMesh.new()
	flag.orientation = PlaneMesh.FACE_Z
	flag.size = Vector2(0.395, 0.285)
	flag.subdivide_depth = 2
	flag.subdivide_width = 3
	_both_walls(func(wall: Node3D, which: int) -> void:
		# Both strings meet at one tack in the inside corner.
		var start := -1.94 if which == 0 else -1.835
		var last := Vector3.INF
		for i in 10:
			var x := start + 3.775 * i / 9.0
			var here := Vector3(x, 1.32 - 0.075 * (1.0 - pow((i - 4.5) / 4.5, 2.0)), 0.165)
			if i == 0 or i == 9:
				Felt.add(wall, Felt.tube(0.012, 0.012, 0.19), string, here - Vector3(0, 0, 0.09), Vector3.ONE, Vector3(90, 0, 0))
				if i == 9 or which == 0:
					Felt.add(wall, Felt.ball(0.032), Felt.shiny(GOLD), here)
			if last != Vector3.INF:
				var middle := (here + last) / 2
				var angle := atan2(here.y - last.y, here.x - last.x)
				Felt.add(wall, cord, string, middle, Vector3(1, here.distance_to(last) + 0.003, 1),
					Vector3(0, 0, 90 + rad_to_deg(angle)))
				var center := middle + Vector3.DOWN.rotated(Vector3.BACK, angle) * flag.size.y * 0.5
				Felt.add(wall, flag, papers[(i + which * 2) % papers.size()], center, Vector3.ONE,
					Vector3(0, 0, rad_to_deg(angle)))
			last = here)


## The cord ends are hidden inside knots or the next length of cord.
func _cord(radius: float) -> CylinderMesh:
	var thread := Felt.tube(radius, radius, 1.0)
	thread.radial_segments = 5
	thread.rings = 0
	thread.cap_top = false
	thread.cap_bottom = false
	return thread


func _build_balloons() -> void:
	_waiting_mat()
	var thread := _cord(0.008)
	var string := Felt.material(CREAM, false)
	# A balloon bunch tied behind the left corner.
	var balloons := Node3D.new()
	balloons.position = Vector3(-2.35, 0, -1.8)
	add_child(balloons)
	var foot := Vector3(-0.05, -0.3, 0.1)
	var tie := foot + Vector3(0, 0.115, 0)
	Felt.contact_shadow(balloons, 0.215, foot - Vector3(0, 0.01, 0))
	var wrap := Felt.patterned(Felt.Pattern.GINGHAM, Color("c84462"), Color("ffacaa"), 22.0)
	Felt.add(balloons, Felt.lathe([Vector2(0, 0.11), Vector2(0.055, 0.105), Vector2(0.09, 0.075),
		Vector2(0.09, 0.016), Vector2(0.073, 0.0)], 6, 0.006), wrap, foot, Vector3(1, 1, 0.86))
	for side: int in [-1, 1]:
		Felt.add(balloons, Felt.hoop(0.018, 0.034), string, tie + Vector3(side * 0.035, 0.014, 0.008),
			Vector3(1.4, 1, 0.75), Vector3(58, 0, side * 28))
		Felt.add(balloons, Felt.pill(0.01, 0.092), string, tie + Vector3(side * 0.022, -0.02, 0.044),
			Vector3.ONE, Vector3(-58, 0, side * 25))
	Felt.add(balloons, Felt.ball(0.023), string, tie)
	for i in 4:
		var at: Vector3 = [Vector3(0, 1.55, 0), Vector3(-0.32, 1.25, 0.12), Vector3(0.20, 1.2, 0.28), Vector3(-0.12, 0.98, 0.38)][i]
		var color: Color = [CORAL, GOLD, PINK, LILAC][i]
		var mat := Felt.patterned(Felt.Pattern.DOTS, color, CREAM, 5.0) if i % 2 == 0 else Felt.material(color)
		Felt.add(balloons, Felt.ball(0.24), mat, at, Vector3(1, 1.15, 1))
		Felt.add(balloons, Felt.tube(0.05, 0.01, 0.06), Felt.material(color, false), at - Vector3(0, 0.29, 0))
		var knot := at - Vector3(0, 0.3, 0)
		var bend := Vector3(0.035 if i % 2 == 0 else -0.035, 0, 0.02)
		var last := tie
		for step in range(1, 6):
			var t := step / 5.0
			var point := tie.lerp(knot, t) + bend * (4.0 * t * (1.0 - t))
			var part := Felt.add(balloons, thread, string, (point + last) / 2, Vector3(1, point.distance_to(last) + 0.001, 1))
			part.quaternion = Quaternion(Vector3.UP, (point - last).normalized())
			last = point
	_marigolds(Vector3(-2.42, -0.3, 1.55), 1.0)
	_marigolds(Vector3(-2.40, -0.3, 0.75), 0.8)


func _marigolds(at: Vector3, size: float) -> void:
	var pot := Node3D.new()
	pot.position = at
	pot.scale = Vector3.ONE * size
	add_child(pot)
	Felt.contact_shadow(pot, 0.28)
	Felt.add(pot, Felt.lathe([Vector2(0.0, 0.24), Vector2(0.17, 0.24), Vector2(0.19, 0.27), Vector2(0.2, 0.21), Vector2(0.165, 0.19), Vector2(0.12, 0.0)]), Felt.material(Color("c8643f"), false))
	Felt.stitch_ring(pot, Vector3(0, 0.12, 0), 0.152, 18, Vector3(0.035, 0.013, 0.013))
	for i in 5:
		var angle := TAU * i / 5
		var out := 0.0 if i == 4 else 0.12
		var head := Vector3(sin(angle) * out, 0.42 + (0.08 if i == 4 else 0.02 * i), cos(angle) * out)
		var mat := Felt.material([GOLD, CORAL][i % 2], false)
		for layer in 3:
			Felt.add(pot, Felt.lathe([Vector2(0.0, 0.03), Vector2(0.05, 0.02), Vector2(0.085, 0.0)], 9, 0.016, 27), mat,
				head + Vector3(0, layer * 0.024, 0), Vector3.ONE * (1.0 - layer * 0.25), Vector3(0, layer * 20, 0))
		Felt.add(pot, Felt.leaf(0.045, 0.2, 0.012), Felt.material(Color("6f9a55"), false), Vector3(0, 0.24, 0), Vector3.ONE, Vector3(48, rad_to_deg(angle) + 30, 0))


func _flower(parent: Node3D, at: Vector3, size: float, color: Color) -> void:
	var mat := Felt.material(color, false)
	var petal := Felt.ball(size * 0.5)
	for i in 6:
		var angle := TAU * i / 6
		Felt.add(parent, petal, mat, at + Vector3(sin(angle), cos(angle), 0) * size * 0.62, Vector3(1, 1, 0.3))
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
	_swatches(Vector3(-4.66, -0.3, 1.65))
	for spec: Array in [[Vector3(-3.58, -0.26, 2.99), CORAL], [Vector3(-1.9, -0.26, 4.6), CREAM], [Vector3(3.76, -0.26, 2.85), TEAL],
			[Vector3(-1.2, -0.26, -3.9), GOLD], [Vector3(5.8, -0.26, -1.0), PINK], [Vector3(1.65, -0.26, 3.97), LILAC]]:
		Felt.button(self, spec[0], Vector3(0, spec[0].x * 50, 0), 0.4, spec[1])
		Felt.contact_shadow(self, 0.72, spec[0] + Vector3(0, -0.04, 0))


func _spool(at: Vector3, color: Color, size: float) -> void:
	var spool := Node3D.new()
	spool.position = at
	spool.scale = Vector3.ONE * size
	add_child(spool)
	Felt.contact_shadow(spool, 1.36)
	Felt.contact_shadow(spool, 0.94, Vector3(0, -0.01, 0))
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
	var loop := Felt.hoop(size * 0.965, size * 1.035)
	loop.rings = 32
	loop.ring_segments = 5
	for i in 5:
		Felt.add(self, loop, Felt.material(color.lightened(0.08), false), at, Vector3.ONE, Vector3(i * 37, i * 61, i * 23))
	if needles:
		for side: int in [-1, 1]:
			var needle := Felt.add(self, Felt.pill(0.045, 2.9), Felt.material(Color("c98a4b"), false), at + Vector3(0.1 * side, 0.7, 0), Vector3.ONE, Vector3(12, 0, 38 * side))
			Felt.add(needle, Felt.ball(0.12), Felt.material(CORAL, false), Vector3(0, 1.45, 0))


func _pincushion(at: Vector3) -> void:
	var cushion := Node3D.new()
	cushion.add_to_group(&"pincushion")
	cushion.visible = false # Joined by itself, so it can be moved.
	cushion.position = at
	add_child(cushion)
	Felt.contact_shadow(cushion, 0.85)
	var red := Felt.material(Color("cf3f3f"))
	var segment := Felt.ball(0.36)
	segment.radial_segments = 16
	segment.rings = 8
	for i in 6: # Six stuffed segments make the tomato.
		var angle := TAU * i / 6
		Felt.add(cushion, segment, red, Vector3(sin(angle) * 0.22, 0.32, cos(angle) * 0.22), Vector3(1, 0.88, 1))
	for i in 5:
		Felt.add(cushion, Felt.leaf(0.07, 0.36, 0.02), Felt.material(Color("5f8f4d"), false), Vector3(0, 0.62, 0), Vector3.ONE, Vector3(82, i * 72, 0))
	var steel := Felt.shiny(Color("c9ccd4"), 0.3)
	var pinhead := Felt.ball(0.055)
	pinhead.radial_segments = 10
	pinhead.rings = 5
	for i in 6:
		var angle := TAU * i / 6 + 0.4
		var lean := Vector3(sin(angle) * 0.55, 1.0, cos(angle) * 0.55).normalized()
		var pin := Felt.add(cushion, Felt.tube(0.012, 0.012, 0.42), steel, Vector3(0, 0.40, 0) + lean * 0.45)
		pin.quaternion = Quaternion(Vector3.UP, lean)
		Felt.add(pin, pinhead, Felt.material([GOLD, TEAL, CREAM][i % 3], false), Vector3(0, 0.23, 0))


## A yellow tape measure wandering across the front of the table.
func _tape_measure() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 60
	var along := 0.0
	var last := Vector3.INF
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var here := Vector3(lerpf(-7.5, 7.5, t), -0.285, 3.48 + sin(t * 9.0) * 0.35)
		if last != Vector3.INF:
			along += here.distance_to(last)
		var ahead := Vector3(15.0, 0, cos(t * 9.0) * 3.15).normalized()
		var side := Vector3(-ahead.z, 0, ahead.x)
		last = here
		# Turn both bound edges down onto the table.
		for edge: float in [-1.0, -0.91, 0.91, 1.0]:
			tool.set_uv(Vector2(along, 0.5 + edge * 0.5))
			var drop := 0.014 if absf(edge) == 1.0 else 0.0
			tool.add_vertex(here + side * edge * 0.17 + Vector3.DOWN * drop)
	for i in STEPS:
		for j in 3:
			var k := i * 4 + j
			for corner: int in [k, k + 4, k + 1, k + 1, k + 4, k + 5]:
				tool.add_index(corner)
	tool.generate_normals()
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
	var scrap := _pinked(1.25)
	for i in 4:
		Felt.add(self, scrap, fabrics[i], at + Vector3(sin(i * 2.1) * 0.1, 0.045 + i * 0.045, cos(i * 1.7) * 0.1), Vector3.ONE, Vector3(0, i * 17 - 20, 0))


func _pinked(size: float) -> ArrayMesh:
	const TEETH := 12
	var outline: Array[Vector3] = []
	for side in 4:
		var turn := Basis(Vector3.UP, -PI / 2 * side)
		for i in TEETH * 2:
			outline.append(turn * Vector3((i / (TEETH * 2.0) - 0.5) * size, 0, -size / 2 + (0.05 if i % 2 else 0.0)))
	return _scrap(outline, 0.045)


func _scrap(outline: Array[Vector3], thickness: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A fan would double back on itself at the scallops of a long, narrow scrap.
	var border := PackedVector2Array()
	for point in outline:
		border.append(Vector2(point.x, point.z))
	tool.set_smooth_group(-1)
	for index in Geometry2D.triangulate_polygon(border):
		tool.add_vertex(outline[index])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var down := Vector3(0, -thickness, 0)
		for point: Vector3 in [a, a + down, b, b, a + down, b + down]:
			tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()
