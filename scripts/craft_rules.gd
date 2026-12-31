class_name CraftRules
extends RefCounted
## Rules for the four planning activities, with no visuals, so tests can check
## that every one can be finished.

# --- Location: the pop-up set -----------------------------------------------

const ITEMS: Array[StringName] = [&"window_wall", &"china_cabinet", &"sofa", &"lamp"]
const BLOCKED_AT_FIRST: Array[StringName] = [&"window_wall", &"lamp"]
## Pulling a tab moves both of its things in or out of Estela's way.
const TABS := {
	&"window": [&"window_wall", &"china_cabinet"],
	&"rug": [&"china_cabinet", &"sofa"],
	&"corner": [&"sofa", &"lamp"],
}


static func in_the_way(pulled: Array) -> Array[StringName]:
	var found: Array[StringName] = []
	for item in ITEMS:
		var blocked := item in BLOCKED_AT_FIRST
		for tab: String in pulled:
			if item in TABS[StringName(tab)]:
				blocked = not blocked
		if blocked:
			found.append(item)
	return found


# --- Dress: cutting from scraps ---------------------------------------------

const SHAPES := {
	&"bodice": ["X.X", "XXX"], &"sleeve_left": ["XX", "X."], &"sleeve_right": ["XX", ".X"],
	&"bell": [".XX.", "XXXX", "XXXX"], &"slim": ["XX", "XX", "XX"],
}
## Rows and columns in each square scrap. Stripes run down the first and
## across the second.
const SCRAPS: Array[int] = [4, 3]


static func pieces(skirt: StringName) -> Array[StringName]:
	return [skirt, &"bodice", &"sleeve_left", &"sleeve_right"]


## The squares a piece covers after some quarter turns, from its top-left corner.
static func squares(piece: StringName, turns: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var rows: Array = SHAPES[piece]
	var high := rows.size()
	var wide: int = rows[0].length()
	for y in high:
		for x in wide:
			if rows[y][x] != "X":
				continue
			match posmod(turns, 4):
				0: found.append(Vector2i(x, y))
				1: found.append(Vector2i(high - 1 - y, x))
				2: found.append(Vector2i(wide - 1 - x, high - 1 - y))
				3: found.append(Vector2i(y, wide - 1 - x))
	return found


static func extent(piece: StringName, turns: int) -> Vector2i:
	var most := Vector2i.ZERO
	for square in squares(piece, turns):
		most = most.max(square + Vector2i.ONE)
	return most


static func stripes_match(scrap: int, turns: int) -> bool:
	return posmod(turns, 2) == scrap


## Why a piece can't go somewhere: "edge", "overlap", "stripes", or "" if it can.
## `laid` maps pieces to [scrap, column, row, turns].
static func problem(piece: StringName, spot: Array, laid: Dictionary) -> StringName:
	var taken := {}
	for other: StringName in laid:
		if other != piece and laid[other][0] == spot[0]:
			for square in squares(other, laid[other][3]):
				taken[square + Vector2i(laid[other][1], laid[other][2])] = true
	var overlaps := false
	for square in squares(piece, spot[3]):
		var at := square + Vector2i(spot[1], spot[2])
		if at.x < 0 or at.y < 0 or at.x >= SCRAPS[spot[0]] or at.y >= SCRAPS[spot[0]]:
			return &"edge"
		overlaps = overlaps or taken.has(at)
	if overlaps:
		return &"overlap"
	return &"" if stripes_match(spot[0], spot[3]) else &"stripes"


## Finishes a layout that has some pieces laid already, or returns {}.
static func finish_layout(skirt: StringName, laid := {}) -> Dictionary:
	for piece in pieces(skirt):
		if laid.has(piece):
			continue
		for scrap in SCRAPS.size():
			for turns: int in [scrap, scrap + 2]:
				for y in SCRAPS[scrap]:
					for x in SCRAPS[scrap]:
						if problem(piece, [scrap, x, y, turns], laid) != &"":
							continue
						var next := laid.duplicate()
						next[piece] = [scrap, x, y, turns]
						var done := finish_layout(skirt, next)
						if not done.is_empty():
							return done
		return {}
	return laid


# --- Food: Abuela's lost recipe ---------------------------------------------

const RECIPES := {
	&"cake": [&"flour", &"eggs", &"milk", &"cinnamon"],
	&"tacos": [&"tortilla", &"beans", &"cheese", &"salsa"],
}
const PANTRY := {
	&"cake": [&"milk", &"hot_sauce", &"cinnamon", &"flour", &"button", &"eggs"],
	&"tacos": [&"cheese", &"button", &"tortilla", &"salsa", &"frosting", &"beans"],
}


## Abuela's face at each spoonful: "right", "moment" for something that belongs
## at another time, or "stranger" for something that isn't in the recipe.
static func taste(dish: StringName, order: Array) -> Array[StringName]:
	var faces: Array[StringName] = []
	for i in order.size():
		if order[i] == RECIPES[dish][i]:
			faces.append(&"right")
		elif order[i] in RECIPES[dish]:
			faces.append(&"moment")
		else:
			faces.append(&"stranger")
	return faces


# --- Decorations: folded paper ----------------------------------------------

## The folded sheet has three columns, fold to open edge, and three rows.
const SNIPS := 3
const CUTS: Array[StringName] = [&"diamond", &"circle", &"notch"]
## Mamá's banner, as [cut, column, row].
const PATTERN := [["diamond", 0, 1], ["circle", 1, 1], ["notch", 2, 1]]


static func matches_mamas(snips: Array) -> bool:
	return snips.size() == PATTERN.size() and PATTERN.all(func(snip: Array) -> bool:
		return snips.any(func(other: Array) -> bool:
			return other[0] == snip[0] and int(other[1]) == snip[1] and int(other[2]) == snip[2]))
