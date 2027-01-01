class_name FiestaRoom
extends PlaySet
## A party floor of any shape: quilted tiles on a cardboard stage, with a wall
## behind, room for a punch bowl on the left and a waiting mat on the right.

const LEFT := 2.35
const FRONT := 0.75
## Waiting guests stand in rows of this many, from back to front.
const DEEP := 5
const BOARD := -0.05

var rules: PlacementRules


static func create(of: PlacementRules) -> FiestaRoom:
	var room := FiestaRoom.new()
	room.rules = of
	return room


func center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - (rules.size.x - 1) / 2.0, 0, cell.y - (rules.size.y - 1) / 2.0)


func cell_at(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x + (rules.size.x - 1) / 2.0), roundi(point.z + (rules.size.y - 1) / 2.0))


func waiting_columns() -> int:
	return ceili(rules.pieces.size() / float(DEEP))


func waiting(index: int) -> Vector3:
	var column := index / DEEP
	var here := mini(rules.pieces.size() - column * DEEP, DEEP)
	return Vector3(rules.size.x / 2.0 + 0.85 + column * 0.95, 0.0, (index % DEEP - (here - 1) / 2.0) * 1.05 + 0.5)


## The whole stage, on the ground: x and z.
func bounds() -> Rect2:
	var half := Vector2(rules.size) / 2.0
	var deep := maxf(half.y, 2.0)
	var right := half.x + 0.45 + waiting_columns() * 0.95
	return Rect2(-half.x - LEFT, -deep - 0.15, half.x + LEFT + right, deep * 2.0 + 0.15 + FRONT)


## Big as a paddling pool, front left, where her tail sends people.
func bowl_spot() -> Vector3:
	return center(Vector2i(0, rules.mark.y)) + Vector3(-1.45, BOARD, 0.75)


## Where she waits: the front left corner, or the clearest place near it when
## the punch bowl got there first.
func estela_spot() -> Vector3:
	var room := bounds()
	var bowl := bowl_spot()
	var corner := Vector3(room.position.x + 1.45, BOARD, room.end.y - 1.15)
	var best := corner
	var most := -INF
	for spot: Vector3 in [corner, Vector3(bowl.x + 2.0, BOARD, room.end.y - 0.95), Vector3(room.position.x + 1.45, BOARD, bowl.z - 2.0)]:
		var clear := minf(spot.distance_to(bowl) - 0.9, 0.9)
		for cell in rules.spots + [rules.mark]:
			clear = minf(clear, spot.distance_to(center(cell)) - 0.4)
		if spot == corner:
			clear += 0.25
		if clear > most:
			most = clear
			best = spot
	return best


## The carpet from its far end to her mark, one point for each tile.
func carpet() -> Array[Vector3]:
	var cells: Array[Vector2i] = [rules.mark]
	var going := true
	while going:
		going = false
		for cell in rules.beside(cells[-1]):
			if rules.at(cell) == "c" and cell not in cells:
				cells.append(cell)
				going = true
				break
	var path: Array[Vector3] = []
	for cell in cells:
		path.push_front(center(cell))
	var way := (path[0] - path[1]).normalized() if path.size() > 1 else Vector3.BACK
	path.push_front(path[0] + way * 0.9)
	return path


func _build_table() -> void:
	pass


func _build_props() -> void:
	pass


func _build_floor() -> void:
	var room := bounds()
	var middle := Vector3(room.get_center().x, 0, room.get_center().y)
	Felt.add(self, Felt.box(Vector3(room.size.x + 0.12, 0.10, room.size.y + 0.12)), Felt.material(Color("bd8d5c"), false), middle + Vector3(0, -0.25, 0))
	Felt.add(self, Felt.box(Vector3(room.size.x, 0.16, room.size.y)), Felt.patterned(Felt.Pattern.GINGHAM, Color("b9886f"), Color("ad7a63"), 3.0), middle + Vector3(0, BOARD - 0.08, 0))
	var edge: Array[Transform3D] = []
	for i in int(room.size.x / 0.13):
		edge.append(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(room.position.x + 0.07 + i * 0.13, BOARD - 0.07, room.end.y + 0.005)))
	Felt.stitches(self, edge, Vector3(0.09, 0.02, 0.02))

	var gold := Felt.material(GOLD, false)
	var tile := _cushion(0.985, 0.05)
	var under := Felt.material(Color("7d4a52"), false)
	var fabrics := _floor_fabrics()
	var seams: Array[Transform3D] = []
	for row in rules.size.y:
		for column in rules.size.x:
			var cell := Vector2i(column, row)
			var kind := rules.at(cell)
			if kind == "#":
				continue
			var at := center(cell)
			Felt.add(self, Felt.box(Vector3(1.08, 0.05, 1.08)), under, at + Vector3(0, -0.045, 0))
			var fabric: Material = gold if kind in ["c", "M"] else fabrics[1 if (row + column) % 2 else (0 if (row + column * 3) % 4 == 0 else 2)]
			Felt.add(self, tile, fabric, at - Vector3(0, 0.05, 0))
			for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if rules.at(cell + way) == "#":
					continue
				for i in 7:
					var along := -0.42 + i * 0.14
					var side := Vector3(0.5, 0.004, along) if way.x else Vector3(along, 0.004, 0.5)
					seams.append(Transform3D(Basis.IDENTITY if way.x else Basis(Vector3.UP, PI / 2), at + side))
	Felt.stitches(self, seams, Vector3(0.085, 0.017, 0.017))

	# Her mark: a crocheted doily.
	var spot := center(rules.mark) + Vector3(0, 0.004, 0)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.012), Vector2(0.30, 0.012), Vector2(0.38, 0.010), Vector2(0.40, 0.0)], 14, 0.022), Felt.material(CORAL, false), spot)
	Felt.add(self, Felt.lathe([Vector2(0.0, 0.018), Vector2(0.26, 0.018), Vector2(0.29, 0.012)], 14, 0.012), Felt.material(Color("f8c65a"), false), spot)
	Felt.stitch_ring(self, spot + Vector3(0, 0.02, 0), 0.23, 22, Vector3(0.04, 0.014, 0.014))

	# A crocheted mat for everyone who hasn't been placed yet.
	var columns := waiting_columns()
	if columns == 0:
		return
	var rows := mini(rules.pieces.size(), DEEP)
	var mat_size := Vector2(columns * 0.95, rows * 1.05)
	var mat_middle := Vector3(rules.size.x / 2.0 + 0.85 + (columns - 1) * 0.475, BOARD, 0.5)
	Felt.add(self, _cushion(1.0, 0.03), Felt.material(Color("e8d3af"), false), mat_middle, Vector3(mat_size.x, 1, mat_size.y))
	var ring: Array[Transform3D] = []
	for side: int in [-1, 1]:
		for i in int(mat_size.y / 0.14):
			ring.append(Transform3D(Basis(Vector3.UP, PI / 2), mat_middle + Vector3(side * (mat_size.x / 2 - 0.08), 0.034, -mat_size.y / 2 + 0.07 + i * 0.14)))
		for i in int(mat_size.x / 0.14):
			ring.append(Transform3D(Basis.IDENTITY, mat_middle + Vector3(-mat_size.x / 2 + 0.07 + i * 0.14, 0.034, side * (mat_size.y / 2 - 0.08))))
	Felt.stitches(self, ring, Vector3(0.09, 0.018, 0.02), Color("c84462"))


func _back_wall() -> Node3D:
	var wall := Node3D.new()
	wall.position = Vector3(bounds().get_center().x, 0, bounds().position.y)
	add_child(wall)
	return wall


func _build_walls() -> void:
	var wide := bounds().size.x
	var fabrics := _wall_fabrics()
	var trim := Felt.material(CREAM, false)
	var wall := _back_wall()
	Felt.add(wall, Felt.box(Vector3(wide + 0.1, WALL_HEIGHT + 0.12, 0.05)), Felt.material(Color("bd8d5c"), false), Vector3(0, WALL_HEIGHT / 2 - 0.08, -0.11))
	Felt.add(wall, Felt.box(Vector3(wide, WALL_HEIGHT, 0.08)), fabrics[0], Vector3(0, WALL_HEIGHT / 2, -0.06))
	Felt.add(wall, Felt.box(Vector3(wide, 0.42, 0.10)), fabrics[1], Vector3(0, 0.21, -0.04))
	Felt.add(wall, Felt.pill(0.03, wide), trim, Vector3(0, 0.43, 0.01), Vector3.ONE, Vector3(0, 0, 90))
	Felt.add(wall, Felt.pill(0.062, wide + 0.16), trim, Vector3(0, WALL_HEIGHT, -0.06), Vector3(1, 1, 1.1), Vector3(0, 0, 90))
	var over: Array[Transform3D] = []
	for i in int(wide / 0.1):
		over.append(Transform3D(Basis(Vector3.BACK, PI / 2 + 0.25), Vector3(-wide / 2 + 0.05 + i * 0.1, WALL_HEIGHT + 0.005, 0.008)))
	Felt.stitches(wall, over, Vector3(0.10, 0.02, 0.02), CORAL)


func _build_window() -> void:
	var before := get_child_count()
	super() # Hung for a floor of four by four, so move each piece to this wall.
	var shift := Vector3(0, 0, bounds().position.y + 2.0)
	for i in range(before, get_child_count()):
		var thing: Node3D = get_child(i)
		thing.position += shift
		if thing.rotation.y != 0.0: # The hoop from the side wall.
			thing.rotation.y = 0.0
			thing.position = Vector3(bounds().position.x + 0.9, 0.8, bounds().position.y + 0.04)


func _build_party() -> void:
	var wall := _back_wall()
	var wide := bounds().size.x
	var string := Felt.material(CREAM, false)
	var flag := PlaneMesh.new()
	flag.orientation = PlaneMesh.FACE_Z
	flag.size = Vector2(0.40, 0.31)
	flag.subdivide_depth = 3
	var papers: Array[Material] = []
	for color: Color in [Color("e2557c"), GOLD, LILAC, Color("5aa86a"), CORAL, TEAL]:
		papers.append(_flag_paper(color))
	var count := roundi(wide / 0.4356)
	var last := Vector3.INF
	for i in count + 1:
		var t := i / float(count) * 2.0 - 1.0
		var here := Vector3(t * (wide / 2 - 0.05), 1.29 - 0.10 * (1.0 - t * t), 0.13)
		if last != Vector3.INF:
			var middle := (here + last) / 2
			var slope := rad_to_deg(atan2(here.y - last.y, here.x - last.x))
			Felt.add(wall, Felt.pill(0.008, here.distance_to(last) + 0.01), string, middle, Vector3.ONE, Vector3(0, 0, 90 + slope))
			Felt.add(wall, flag, papers[i % 6], middle - Vector3(0, 0.155, 0), Vector3.ONE, Vector3(0, 0, slope))
		last = here
	_marigolds(Vector3(bounds().end.x - 0.4, BOARD, bounds().position.y + 0.35), 0.8)


## Something of the room's own on that square, if there is any.
func standing_at(_cell: Vector2i) -> Node3D:
	return null
