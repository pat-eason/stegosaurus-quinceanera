class_name HallRoom
extends FiestaRoom
## The player's own hall, opened up for the party: the punch bowl on the left,
## and a mat on the right for everybody still waiting to be placed.

const SIDE := 2.6
const MAT := 5.3

var hall: RunHall
var saved: Dictionary
## Filled in when the show starts, so she walks around people.
var plan := {}


static func from(of: HallRules, decor: Dictionary) -> HallRoom:
	var room := HallRoom.new()
	room.rules = of
	room.saved = decor
	return room


func _ready() -> void:
	hall = RunHall.open(saved)
	add_child(hall)
	var wood := Felt.patterned(Felt.Pattern.GINGHAM, Color("b9886f"), Color("ad7a63"), 3.0)
	var wide := 8.0 + SIDE * 2.0
	Felt.add(self, Felt.box(Vector3(wide, 0.1, 7.75)), wood, Vector3(0, BOARD - 0.24, 0.78))
	for side: int in [-1, 1]:
		Felt.add(self, Felt.box(Vector3(SIDE, 0.16, 6.2)), wood, Vector3(side * (4.0 + SIDE / 2), BOARD - 0.08, 0))
	Felt.add(self, Felt.box(Vector3(wide, 0.16, 1.55)), wood, Vector3(0, BOARD - 0.08, 3.88))
	Felt.add(self, _cushion(1.0, 0.03), Felt.material(Color("e8d3af"), false), Vector3(MAT, BOARD, -0.1), Vector3(2.0, 1, 4.6))
	var ring: Array[Transform3D] = []
	for side: int in [-1, 1]:
		for i in 32:
			ring.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(MAT + side * 0.92, BOARD + 0.034, -2.29 + i * 0.141)))
		for i in 13:
			ring.append(Transform3D(Basis.IDENTITY, Vector3(MAT - 0.85 + i * 0.141, BOARD + 0.034, -0.1 + side * 2.22)))
	Felt.stitches(self, ring, Vector3(0.09, 0.018, 0.02), Color("c84462"))


func center(cell: Vector2i) -> Vector3:
	var at := super(cell)
	if (rules as HallRules).chairs.has(cell):
		at.y = 0.40
	elif rules.in_tail_reach(cell):
		at.y = 0.03
	return at


## What stands on a square: the top one of a pile, never the floor's own cloth.
func standing_at(cell: Vector2i) -> Node3D:
	var found: Node3D = null
	var best := 0.75
	for one: Array in hall.things:
		var at: Vector3 = (one[0] as Node3D).global_position
		if one[1] in ["dance_floor", "petal_path"] or String(one[1]).contains("rug") or at.y > 1.5:
			continue
		var gap := Vector2(at.x, at.z).distance_to(Vector2(center(cell).x, center(cell).z)) - at.y * 0.5
		if gap < best:
			best = gap
			found = one[0]
	return found


func waiting(index: int) -> Vector3:
	var left := index < 4
	return Vector3(MAT + (-0.47 if left else 0.47), 0.0, (index * 1.1 - 1.75) if left else ((index - 4) * 1.1 - 1.2))


func bounds() -> Rect2:
	return Rect2(-6.4, -2.96, 12.9, 6.3)


func bowl_spot() -> Vector3:
	return Vector3(-5.2, BOARD, 0.6)


func estela_spot() -> Vector3:
	return Vector3(-5.2, BOARD, -1.75)


## From the front of the hall to her mark, around the furniture and, when
## there's a way, around the guests too.
func carpet() -> Array[Vector3]:
	for around: Dictionary in [plan, {}]:
		var taken := {}
		for piece: StringName in around:
			taken[around[piece]] = true
		for chair: Vector2i in (rules as HallRules).chairs:
			taken[chair] = true
		var came := {rules.mark: rules.mark}
		var line: Array[Vector2i] = [rules.mark]
		while not line.is_empty():
			var here: Vector2i = line.pop_front()
			if here.y == rules.size.y - 1:
				var path: Array[Vector3] = [Vector3(center(here).x, 0, 3.6)]
				path.append(center(here))
				while here != rules.mark:
					here = came[here]
					path.append(center(here))
				return path
			for way: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var next := here + way
				if rules.at(next) == "." and not came.has(next) and not taken.has(next):
					came[next] = here
					line.append(next)
	var mark := center(rules.mark)
	return [Vector3(mark.x, 0, 3.6), mark] # Straight in. She says sorry to the table.


## The neighbors, in rows down both sides.
func seats() -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for side: int in [-1, 1]:
		for row in 3:
			for i in 10:
				var at := Vector3(side * (4.55 + row * 0.62), BOARD, -2.7 + i * 0.60 + (row % 2) * 0.3)
				if side < 0 and at.z > -0.9: # The punch gets a clear view, and so does the camera.
					continue
				var way := Vector3(0.5, 0, 0.5) - at
				places.append(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), at))
	return places
