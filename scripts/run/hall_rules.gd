class_name HallRules
extends PlacementRules
## The rules of the puzzle, played in the hall the player furnished. The same
## wishes come true or don't depending on where the chairs, the cake, the
## flowers and the music ended up. If a hall leaves somebody no good place at
## all, that wish is let go, so nobody can ever get stuck.

const FAMILY := ["abuela", "papa", "tia", "primo", "cousins", "madrina", "tio"]
const WISHES := {
	"abuela": ["seat", "see"], "papa": ["walk", "near:food"], "tia": ["near:balloons"], "primo": ["far:garland"],
	"cousins": ["cake"], "madrina": ["near:cake", "far:music"], "tio": ["alone"],
}
const FLOWERS := ["flower_column", "marigold_pot", "vase", "bouquet", "flower_arch", "petal_path"]
## The order wishes are let go in, when a hall can't grant them all.
const LET_GO := [["cousins", "cake"], ["madrina", "far:music"], ["madrina", "near:cake"], ["papa", "near:food"], ["tia", "near:balloons"],
	["tio", "alone"], ["primo", "far:garland"], ["abuela", "see"], ["abuela", "seat"], ["papa", "walk"]]
const TROUBLES := {
	"cousins:cake": "There’s nowhere the little ones can’t see the cake. Something tall beside it would help.",
	"madrina:far:music": "Every place by the cake is by the music too. Madrina has a toast to give.",
	"madrina:near:cake": "Nobody can get near the cake. Madrina will want to stand by it. She’ll want a photo.",
	"papa:near:food": "There’s no room beside the food. Papá cries better on a full stomach.",
	"tia:near:balloons": "The balloons are boxed in. Tía needs to stand beside them.",
	"tio:alone": "It’s so full in here that Tío will fall asleep on somebody.",
	"primo:far:garland": "There are flowers everywhere, and Chuy has one nose.",
	"abuela:see": "I can’t see her from one single chair. Not one. I sat in all of them.",
	"abuela:seat": "Where do I sit? The chairs are all on the dance floor. I am not dancing sitting down.",
	"papa:walk": "Papá can’t get through to her. He has four heels to deliver.",
}
const LIMIT := 9000

var chairs := {}
var food := {}
var cake := Vector2i(-9, -9)
var music := {}
var balloons := {}
var flowers := {}
var _high: Array[Vector2i] = []
var _tried := 0
var _solved: Variant = null


static func of(saved: Dictionary) -> HallRules:
	return HallRules.new(_read(saved))


static func _read(saved: Dictionary) -> Dictionary:
	var things := {}
	for one: Array in saved.get("things", []):
		if Things.every(one[1]).has(one[2]):
			things[int(one[0])] = {"family": one[1], "kind": one[2], "at": Vector3(one[4], one[5], one[6]), "turn": int(one[7]), "on": int(one[8])}
	var grid := []
	for row in Run.SQUARES.y:
		grid.append([".", ".", ".", ".", ".", ".", ".", "."])
	var found := {"chairs": [], "food": [], "cake": Vector2i(-9, -9), "music": [], "balloons": [], "flowers": [], "high": []}
	var mark := Vector2i(4, 3)
	for id: int in things:
		var thing: Dictionary = things[id]
		var at: Vector3 = thing.at
		if things.has(thing.on): # Where it really is, down through the pile.
			var under: Dictionary = things[thing.on]
			at = under.at + Basis(Vector3.UP, under.turn * PI / 4) * at
		var cells := Run.cells(thing.kind, at, thing.turn)
		if thing.kind == "dance_floor":
			mark = cells[4]
		elif thing.kind == "party_chair":
			found.chairs.append_array(cells)
		if thing.kind in ["feast_table"]:
			found.food.append_array(cells)
		if thing.kind == "cake_tower":
			found.cake = cells[0]
		if thing.kind == "jukebox":
			found.music.append_array(cells)
		if thing.kind == "balloons":
			found.balloons.append_array(cells)
		if thing.kind in FLOWERS:
			found.flowers.append_array(cells)
		if thing.on < 0 and Run.is_solid(thing.family, thing.kind):
			for cell in cells:
				grid[cell.y][cell.x] = "T"
				if Things.facts(thing.family, thing.kind).size.y > 0.95:
					found.high.append(cell)
	for y in Run.SQUARES.y: # The dance floor itself is always clear.
		for x in Run.SQUARES.x:
			if maxi(absi(x - mark.x), absi(y - mark.y)) <= 1:
				grid[y][x] = "."
	grid[mark.y][mark.x] = "M"
	found.merge({"number": 1, "moment": "Estela’s party", "line": "Oh! Everybody came. Did everybody eat? Is anybody standing? Sorry!",
		"map": grid.map(func(row: Array) -> String: return "".join(row)), "pieces": FAMILY, "wishes": WISHES.duplicate(true), "solutions": []})
	return found


func _init(from: Dictionary) -> void:
	super(from)
	for cell: Vector2i in from.chairs:
		chairs[cell] = true
	for cell: Vector2i in from.food:
		food[cell] = true
	cake = from.cake
	for cell: Vector2i in from.music:
		music[cell] = true
	for cell: Vector2i in from.balloons:
		balloons[cell] = true
	for cell: Vector2i in from.flowers:
		flowers[cell] = true
	_high.assign(from.high)
	settle()


func _tall(plan: Dictionary) -> Array[Vector2i]:
	var tall := _high.duplicate()
	for piece: StringName in plan:
		tall.append(plan[piece])
	return tall


## Lets go of as few wishes as this hall needs. Returns what was let go.
func settle() -> Array:
	var gone := []
	for step in LET_GO.size() + 1:
		_solved = _solve({})
		if _solved != null or step == LET_GO.size():
			break
		# Whoever has no good place at all goes first, then the least important.
		var next: Array = []
		for pair: Array in LET_GO:
			if pair[1] in puzzle.wishes[pair[0]] and _places(StringName(pair[0]), {}).is_empty():
				next = pair
				break
		if next.is_empty():
			for pair: Array in LET_GO:
				if pair[1] in puzzle.wishes[pair[0]]:
					next = pair
					break
		puzzle.wishes[next[0]].erase(next[1])
		gone.append("%s:%s" % next)
	puzzle["gone"] = gone
	return gone


## What Abuela warns about before anybody arrives, or nothing.
func trouble() -> String:
	return TROUBLES[puzzle.gone[0]] if not puzzle.gone.is_empty() else ""


func _touching(cell: Vector2i, of: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for way in AROUND:
		if of.has(cell + way):
			found.append(cell + way)
	return found


## What isn't right, as [disaster, cells to blame, the wish].
func _bothers(plan: Dictionary, piece: StringName) -> Array:
	if not plan.has(piece):
		return []
	var here: Vector2i = plan[piece]
	var found: Array = []
	for wish: String in wishes(piece):
		var blame: Array = []
		match wish:
			"seat":
				if not chairs.has(here):
					found.append([&"no_seat", [], wish])
			"see":
				blame = blockers(plan, here, mark)
				if not blame.is_empty():
					found.append([&"cannot_see", blame, wish])
			"walk":
				if not can_walk(plan, here):
					found.append([&"tripped", beside(here).filter(func(c: Vector2i) -> bool: return c in plan.values() or at(c) == "T"), wish])
			"near:food":
				if _touching(here, food).is_empty():
					found.append([&"missing_food", food.keys().slice(0, 1), wish])
			"near:cake":
				if _touching(here, {cake: true}).is_empty():
					found.append([&"missing_cake", [cake], wish])
			"near:balloons":
				if _touching(here, balloons).is_empty():
					found.append([&"missing_balloons", balloons.keys().slice(0, 1), wish])
			"far:music":
				blame = _touching(here, music)
				if not blame.is_empty():
					found.append([&"upset_music", blame, wish])
			"far:garland":
				blame = _touching(here, flowers)
				if flowers.has(here):
					blame.append(here)
				if not blame.is_empty():
					found.append([&"sneeze", blame, wish])
			"cake":
				if cake.x >= 0 and blockers(plan, here, cake).is_empty():
					found.append([&"cake_eaten", [cake], wish])
			"alone":
				blame = beside(here).filter(func(c: Vector2i) -> bool: return _guest_at(plan, c))
				if not blame.is_empty():
					found.append([&"snore", blame, wish])
	return found


## Everybody who was let down and why, in the words the feed uses.
func let_down(plan: Dictionary) -> Dictionary:
	var all := {}
	for piece in pieces:
		var why := []
		if plan.has(piece) and in_tail_reach(plan[piece]) and piece != &"tio":
			why.append("tail")
		for one: Array in _bothers(plan, piece):
			why.append(one[2])
		if not why.is_empty():
			all[String(piece)] = why
	return all


## Can Estela see any flowers from her mark?
func sees_flowers(plan: Dictionary) -> bool:
	return flowers.keys().any(func(cell: Vector2i) -> bool: return blockers(plan, mark, cell).is_empty())


# --- Finding an answer ------------------------------------------------------

func answer(plan := {}, _dress := "short") -> Array:
	var near: Variant = _solve(plan)
	return [near if near != null else _solved if _solved != null else plan, "gown"]


## Everywhere a guest could be happy, whoever else comes. Nearest to the plan first.
func _places(piece: StringName, plan: Dictionary) -> Array[Vector2i]:
	var good: Array[Vector2i] = []
	var alone := {}
	for cell in spots:
		if in_tail_reach(cell):
			continue
		alone[piece] = cell
		# Others can hide the cake from the cousins, so leave that for later.
		if _bothers(alone, piece).all(func(b: Array) -> bool: return b[0] == &"cake_eaten"):
			good.append(cell)
	if piece == &"cousins": # Best where nothing depends on anybody else.
		good.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return blockers({}, a, cake).size() > blockers({}, b, cake).size())
	if plan.has(piece) and plan[piece] in good:
		good.erase(plan[piece])
		good.push_front(plan[piece])
	return good


func _solve(near: Dictionary) -> Variant:
	var order: Array = []
	for piece in pieces:
		var places := _places(piece, near)
		if places.is_empty():
			return null
		order.append([piece, places])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[1].size() < b[1].size())
	_tried = 0
	return _place(order, 0, {})


func _place(order: Array, which: int, plan: Dictionary) -> Variant:
	if which == order.size():
		for piece in pieces:
			if not _bothers(plan, piece).is_empty():
				return null
		return plan.duplicate()
	var piece: StringName = order[which][0]
	for cell: Vector2i in order[which][1]:
		_tried += 1
		if _tried > LIMIT:
			return null
		if cell in plan.values():
			continue
		plan[piece] = cell
		var fine := true
		for other: StringName in plan: # Only what more guests can't mend.
			for one: Array in _bothers(plan, other):
				if one[0] != &"cake_eaten":
					fine = false
		if fine:
			var done: Variant = _place(order, which + 1, plan)
			if done != null:
				return done
		plan.erase(piece)
	return null
