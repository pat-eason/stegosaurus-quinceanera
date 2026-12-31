class_name BigDayRules
extends RefCounted
## What happens at the party, given everything the player made. Builds on
## RoomRules, and has no visuals so tests can check every layout.
##
## A plan maps each piece to a tile. The hanging banner is different: it maps to
## [tile, side], and hangs on that tile's back edge (0) or right edge (1).

const FOUNTAIN := Vector2i(2, 2)

var patio := false
var bell := false
var tacos := false
var banner := false


static func from(made: Dictionary) -> BigDayRules:
	var rules := BigDayRules.new()
	rules.patio = made.set == "patio"
	rules.bell = made.skirt == "bell"
	rules.tacos = made.dish == "tacos"
	rules.banner = made.banner == "banner"
	return rules


func pieces() -> Array[StringName]:
	var all: Array[StringName] = RoomRules.PIECES.duplicate()
	if tacos:
		all.append(&"tacos")
	if banner:
		all.append(&"banner")
	return all


func can_place(piece: StringName, cell: Vector2i) -> bool:
	if piece == &"banner":
		return can_hang(cell, 0) or can_hang(cell, 1)
	if not RoomRules.in_room(cell) or cell in RoomRules.PATH or (patio and cell == FOUNTAIN):
		return false
	return piece != &"cake" or cell.x == RoomRules.SIZE - 1 or (patio and cell.y == 0)


## The banner hangs between two tiles, so it needs a tile on both sides.
func can_hang(cell: Vector2i, side: int) -> bool:
	return RoomRules.in_room(cell) and RoomRules.in_room(cell + across(side))


static func across(side: int) -> Vector2i:
	return Vector2i.UP if side == 0 else Vector2i.RIGHT


func can_see(a: Vector2i, b: Vector2i, plan: Dictionary) -> bool:
	if a == b or (a.x != b.x and a.y != b.y):
		return false
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var here := a
	while true:
		var next := here + step
		if plan.has(&"banner"):
			var hung: Array = plan[&"banner"]
			var other: Vector2i = hung[0] + across(hung[1])
			if (here == hung[0] and next == other) or (next == hung[0] and here == other):
				return false
		if next == b:
			return true
		if patio and next == FOUNTAIN:
			return false
		for piece: StringName in plan:
			if piece != &"banner" and plan[piece] == next:
				return false
		here = next
	return false


## Pieces standing where the bell skirt needs to pass.
func crowding(plan: Dictionary) -> Array[StringName]:
	var found: Array[StringName] = []
	if bell:
		for piece: StringName in plan:
			if piece != &"banner" and RoomRules.PATH.any(func(tile: Vector2i) -> bool:
					return RoomRules.beside(plan[piece], tile)):
				found.append(piece)
	return found


## Every mishap a complete plan causes, in the order the party plays them.
func mishaps(plan: Dictionary) -> Array[StringName]:
	var cake: Vector2i = plan[&"cake"]
	var cousins: Vector2i = plan[&"cousins"]
	var abuela: Vector2i = plan[&"abuela"]
	var tio: Vector2i = plan[&"tio"]
	var found: Array[StringName] = []
	if RoomRules.beside(tio, abuela):
		found.append(&"snoring")
	if not RoomRules.beside(tio, cake):
		found.append(&"tio_far")
	if tacos:
		if RoomRules.beside(tio, plan[&"tacos"]):
			found.append(&"tio_tacos")
		if not RoomRules.beside(cousins, plan[&"tacos"]):
			found.append(&"cousins_hungry")
	else:
		if can_see(cousins, cake, plan):
			found.append(&"cake_eaten")
		if not RoomRules.beside(cousins, abuela):
			found.append(&"cousins_loose")
	if not crowding(plan).is_empty():
		found.append(&"skirt_stuck")
	if RoomRules.in_tail_sweep(cake):
		found.append(&"cake_flies")
	if tacos and RoomRules.in_tail_sweep(plan[&"tacos"]):
		found.append(&"tacos_fly")
	if not bell: # The big skirt cushions the tail, so guests are only nudged.
		if RoomRules.in_tail_sweep(cousins):
			found.append(&"cousins_bonked")
		if RoomRules.in_tail_sweep(abuela):
			found.append(&"abuela_bonked")
	if not can_see(abuela, RoomRules.TWIRL, plan):
		found.append(&"abuela_cannot_see")
	return found


## A layout that works, as close as possible to the one the player has.
## Used by Abuela's last hint. Plain search, but it skips hopeless branches.
func solve(near := {}) -> Dictionary:
	var best := {}
	var score := -1
	for plan in solutions():
		var same := 0
		for piece: StringName in plan:
			same += 1 if near.get(piece) == plan[piece] else 0
		if same > score:
			score = same
			best = plan
	return best


## Every guest layout that works, each with one banner spot that makes it work.
func solutions() -> Array[Dictionary]:
	var free: Array[Vector2i] = []
	for row in RoomRules.SIZE:
		for column in RoomRules.SIZE:
			if can_place(&"tio", Vector2i(column, row)):
				free.append(Vector2i(column, row))
	var hangs: Array = []
	for row in RoomRules.SIZE:
		for column in RoomRules.SIZE:
			for side in 2:
				if can_hang(Vector2i(column, row), side):
					hangs.append([Vector2i(column, row), side])
	var found: Array[Dictionary] = []
	for cake in free:
		if not can_place(&"cake", cake):
			continue
		for tio in free:
			if not RoomRules.beside(tio, cake):
				continue
			for abuela in free:
				if abuela in [cake, tio] or (abuela.x != RoomRules.TWIRL.x and abuela.y != RoomRules.TWIRL.y):
					continue
				for cousins in free:
					if cousins in [cake, tio, abuela]:
						continue
					for table in (free if tacos else [Vector2i(-1, -1)]):
						if table in [cake, tio, abuela, cousins]:
							continue
						var plan := {&"cake": cake, &"cousins": cousins, &"abuela": abuela, &"tio": tio}
						if tacos:
							plan[&"tacos"] = table
						if not banner:
							if mishaps(plan).is_empty():
								found.append(plan)
							continue
						for hang: Array in hangs:
							plan[&"banner"] = hang
							if mishaps(plan).is_empty():
								found.append(plan)
								break
	return found
