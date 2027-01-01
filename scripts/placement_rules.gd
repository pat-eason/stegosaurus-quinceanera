class_name PlacementRules
extends RefCounted
## The one puzzle of the game: put every guest and decoration somewhere on the
## floor, then see how the party goes. Knows nothing about how it looks.
## Cells are (column, row) from the back left. A plan maps piece to cell.

const FILE := "res://data/estela.json"
const GUESTS: Array[StringName] = [&"abuela", &"primo", &"tia", &"cousins", &"tio", &"papa", &"madrina", &"abuelo",
	&"hermanito", &"foto", &"dama", &"chambelan", &"comadre", &"damita", &"paje"]
## Decorations nobody can see past. Every guest is tall too.
const TALL: Array[StringName] = [&"cake", &"dots", &"stripes"]
## Furniture that belongs to the room and can't move.
const FIXED := {"S": &"speaker", "F": &"fan", "T": &"sweets"}
const AROUND: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## From the middle of a tall piece to its side, in tiles.
const HALF := 0.3

static var _all: Array = []

var puzzle: Dictionary
var size: Vector2i
var mark: Vector2i
var pieces: Array[StringName] = []
## Every cell that something can be put on.
var spots: Array[Vector2i] = []


static func puzzles() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE)).puzzles
	return _all


static func open(number: int) -> PlacementRules:
	return PlacementRules.new(puzzles()[number - 1])


func _init(from: Dictionary) -> void:
	puzzle = from
	size = Vector2i(from.map[0].length(), from.map.size())
	for piece: String in from.pieces:
		pieces.append(StringName(piece))
	for row in size.y:
		for column in size.x:
			var cell := Vector2i(column, row)
			if at(cell) == ".":
				spots.append(cell)
			elif at(cell) == "M":
				mark = cell


## What the floor is here: "." open, "c" carpet, "M" her mark, "#" nothing, or furniture.
func at(cell: Vector2i) -> String:
	if not Rect2i(Vector2i.ZERO, size).has_point(cell):
		return "#"
	return puzzle.map[cell.y][cell.x]


func beside(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for way in AROUND:
		if at(cell + way) != "#":
			found.append(cell + way)
	return found


func in_tail_reach(cell: Vector2i) -> bool:
	return maxi(absi(cell.x - mark.x), absi(cell.y - mark.y)) <= 1


func wishes(piece: StringName) -> Array:
	return puzzle.wishes.get(String(piece), [])


## Tall things on the straight line between two cells, nearest to the first one
## first. Gaps in the floor never block a view.
func blockers(plan: Dictionary, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var tall := _tall(plan)
	var line := to - from
	var found: Array = []
	for cell in tall:
		if cell == from or cell == to:
			continue
		var enter := 0.0
		var leave := 1.0
		for axis in 2:
			var gap: float = cell[axis] - from[axis]
			if line[axis] == 0:
				if absf(gap) >= HALF:
					enter = 2.0
				continue
			var a := (gap - HALF) / line[axis]
			var b := (gap + HALF) / line[axis]
			enter = maxf(enter, minf(a, b))
			leave = minf(leave, maxf(a, b))
		if leave - enter > 1e-9:
			found.append([enter, cell])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cells: Array[Vector2i] = []
	for one: Array in found:
		cells.append(one[1])
	return cells


## Every cell with something on it that nobody can see past.
func _tall(plan: Dictionary) -> Array[Vector2i]:
	var tall: Array[Vector2i] = []
	for piece: StringName in plan:
		if piece in GUESTS or piece in TALL:
			tall.append(plan[piece])
	for row in size.y:
		for column in size.x:
			if at(Vector2i(column, row)) == "S":
				tall.append(Vector2i(column, row))
	return tall


## The empty tiles that lead to her, around corners if needed, ending beside
## her mark. Starts with where they stand. Empty when every way is closed.
func way_to_her(plan: Dictionary, from: Vector2i) -> Array[Vector2i]:
	var taken := plan.values()
	var came := {from: from}
	var line: Array[Vector2i] = [from]
	while not line.is_empty():
		var here: Vector2i = line.pop_front()
		for cell in beside(here):
			if cell == mark:
				var path: Array[Vector2i] = [here]
				while path[0] != from:
					path.push_front(came[path[0]])
				return path
			if not came.has(cell) and cell not in taken and not FIXED.has(at(cell)):
				came[cell] = here
				line.append(cell)
	return []


func can_walk(plan: Dictionary, from: Vector2i) -> bool:
	return not way_to_her(plan, from).is_empty()


## What bothers a guest where they stand, as [disaster, cells to blame], or an
## empty list if nothing does. Leaves out Estela, who is a surprise.
func bother(plan: Dictionary, piece: StringName) -> Array:
	var all := _bothers(plan, piece)
	return all[0] if not all.is_empty() else []


func _bothers(plan: Dictionary, piece: StringName) -> Array:
	if not plan.has(piece):
		return []
	var here: Vector2i = plan[piece]
	var found: Array = []
	for wish: String in wishes(piece):
		var parts := wish.split(":")
		var thing := StringName(parts[1]) if parts.size() > 1 else &""
		var close: Array[Vector2i] = []
		for cell in beside(here):
			if (plan.has(thing) and plan[thing] == cell) or FIXED.get(at(cell), &"") == thing:
				close.append(cell)
		match parts[0]:
			"far":
				if not close.is_empty():
					found.append([{&"flowers": &"sneeze", &"dots": &"clash"}.get(thing, StringName("upset_%s" % thing)), close])
			"near":
				if close.is_empty():
					var where: Array[Vector2i] = []
					if plan.has(thing):
						where.append(plan[thing])
					found.append([StringName("missing_%s" % thing), where])
			"cake":
				if plan.has(&"cake") and blockers(plan, here, plan[&"cake"]).is_empty():
					found.append([&"cake_eaten", [plan[&"cake"]]])
			"alone":
				var company := beside(here).filter(func(cell: Vector2i) -> bool: return _guest_at(plan, cell))
				if not company.is_empty():
					found.append([&"snore", company])
			"walk":
				if not can_walk(plan, here):
					found.append([&"tripped", beside(here).filter(func(cell: Vector2i) -> bool: return cell in plan.values())])
			"see":
				var tall := blockers(plan, here, mark)
				if not tall.is_empty():
					found.append([&"cannot_see", tall])
	return found


func _guest_at(plan: Dictionary, cell: Vector2i) -> bool:
	return GUESTS.any(func(guest: StringName) -> bool: return plan.has(guest) and plan[guest] == cell)


## Everything that goes wrong, as [disaster, piece, cells to blame], in the
## order the party plays them: before she moves, her twirl, then who missed out.
func mishaps(plan: Dictionary, dress := "short") -> Array:
	var early: Array = []
	var late: Array = []
	if dress == "gown":
		for piece in pieces:
			if plan.has(piece) and plan[piece] in beside(mark):
				early.append([&"squashed", piece, [mark]])
	for piece in pieces:
		for one: Array in _bothers(plan, piece):
			var missed: bool = one[0] in [&"tripped", &"cannot_see"] or String(one[0]).begins_with("missing")
			(late if missed else early).append([one[0], piece, one[1]])
	if dress != "gown":
		for piece in pieces:
			if piece != &"tio" and plan.has(piece) and in_tail_reach(plan[piece]):
				var disaster: StringName = &"bonk" if piece in GUESTS else {&"cake": &"cake_flies", &"flowers": &"petals"}.get(piece, &"pop")
				early.append([disaster, piece, [mark]])
	return early + late


## The known answer that keeps the most pieces where they are, as [plan, dress].
func answer(plan := {}, dress := "short") -> Array:
	var best: Array = []
	var most := -1.0
	for one: Dictionary in puzzle.solutions:
		var places := plan_from(one.places)
		var same := 0.5 if one.dress == dress else 0.0
		for piece: StringName in places:
			if plan.get(piece) == places[piece]:
				same += 1.0
		if same > most:
			most = same
			best = [places, one.dress]
	return best


## The data lists places as [row, column].
static func plan_from(places: Dictionary) -> Dictionary:
	var plan := {}
	for piece: String in places:
		plan[StringName(piece)] = Vector2i(int(places[piece][1]), int(places[piece][0]))
	return plan
