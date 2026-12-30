class_name RoomRules
extends RefCounted
## The rules of Estela's room, with no visuals, so tests can check every layout.
## Tiles are (column, row). Row 0 is the back wall, column 3 is the right wall.

const SIZE := 4
const TWIRL := Vector2i(1, 1)
const PATH: Array[Vector2i] = [Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1)]
const PIECES: Array[StringName] = [&"cake", &"cousins", &"abuela", &"tio"]


static func in_room(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIZE and cell.y < SIZE


## Where a piece may be put down. Everything else is allowed, and may go wrong.
static func can_place(piece: StringName, cell: Vector2i) -> bool:
	if not in_room(cell) or cell in PATH:
		return false
	return piece != &"cake" or cell.x == SIZE - 1


static func in_tail_sweep(cell: Vector2i) -> bool:
	return maxi(absi(cell.x - TWIRL.x), absi(cell.y - TWIRL.y)) <= 1


static func beside(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


## True when a and b share a row or column with nobody standing between them.
static func can_see(a: Vector2i, b: Vector2i, plan: Dictionary) -> bool:
	if a == b or (a.x != b.x and a.y != b.y):
		return false
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var cell := a + step
	while cell != b:
		if cell in plan.values():
			return false
		cell += step
	return true


## Every mishap a complete plan causes, in the order the party plays them.
static func mishaps(plan: Dictionary) -> Array[StringName]:
	var cake: Vector2i = plan[&"cake"]
	var cousins: Vector2i = plan[&"cousins"]
	var abuela: Vector2i = plan[&"abuela"]
	var tio: Vector2i = plan[&"tio"]
	var found: Array[StringName] = []
	if beside(tio, abuela):
		found.append(&"snoring")
	if not beside(tio, cake):
		found.append(&"tio_far")
	if can_see(cousins, cake, plan):
		found.append(&"cake_eaten")
	if not beside(cousins, abuela):
		found.append(&"cousins_loose")
	if in_tail_sweep(cousins):
		found.append(&"cousins_bonked")
	if in_tail_sweep(abuela):
		found.append(&"abuela_bonked")
	if not can_see(abuela, TWIRL, plan):
		found.append(&"abuela_cannot_see")
	return found
