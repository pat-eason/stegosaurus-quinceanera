class_name Hall
extends PlaySet
## A party hall like a box with its front off: six squares of quilted floor and
## a tall back wall. It comes furnished. Which hall it is changes the fabrics
## and the side everything stands on.

const HALF := Vector2(4.0, 3.0)
const TALL := 2.5
const WALL := -2.96 # Where the face of the back wall is.
const NAMES: Array[String] = ["The old hall", "The garden room", "The grand ballroom"]
## What stands where in the first hall: kind, place, turn in eighths.
const FURNITURE := [
	["window", Vector3(-2.45, 0.78, WALL), 0], ["door", Vector3(0, 0, WALL), 0], ["window", Vector3(2.45, 0.78, WALL), 0],
	["stage", Vector3(2.35, 0, -2.15), 0], ["jukebox", Vector3(-3.5, 0, -2.55), 1], ["cabinet", Vector3(-2.0, 0, -2.6), 0],
	["lamp", Vector3(-1.05, 0, -2.55), 0], ["long_table", Vector3(-2.35, 0, -0.35), 0], ["round_table", Vector3(2.55, 0, 0.75), 0],
	["chair", Vector3(1.75, 0, 0.75), 2], ["chair", Vector3(3.35, 0, 0.75), 6], ["armchair", Vector3(-3.3, 0, 1.15), 1],
	["trunk", Vector3(-2.0, 0, 2.0), 0], ["mirror", Vector3(3.55, 0, 2.2), 7], ["pinata", Vector3(0.75, 2.55, 0.35), 0],
]
## Built in, so they can be cleaned but not moved.
const FIXED: Array[String] = ["window", "door"]

var number := 0
## The eight pieces of floor and wall that are cleaned one at a time.
var surfaces: Array[Node3D] = []


static func create(which: int) -> Hall:
	var hall := Hall.new()
	hall.number = posmod(which, NAMES.size())
	return hall


func _ready() -> void:
	_build_floor()
	_build_walls()
	_simplify_stitches()
	for part in surfaces: # Each is cleaned on its own, so each stays its own mesh.
		Felt.merge(part)


## Every piece of furniture as [kind, place, turn], mirrored in the second hall.
func furniture() -> Array:
	var list := []
	for piece: Array in FURNITURE:
		var place: Vector3 = piece[1]
		var turn: int = piece[2]
		if number == 1:
			place.x = -place.x
			turn = posmod(-turn, 8)
		list.append([piece[0], place, turn])
	if number == 2: # A dance floor in the middle, tables at the front.
		for i in list.size():
			match String(list[i][0]):
				"stage": list[i][1] = Vector3(-2.3, 0, -2.15)
				"jukebox": list[i] = ["jukebox", Vector3(3.5, 0, -2.5), 7]
				"cabinet": list[i][1] = Vector3(2.2, 0, -2.6)
				"lamp": list[i][1] = Vector3(3.55, 0, -1.4)
				"long_table": list[i][1] = Vector3(-2.4, 0, 1.7)
				"armchair": list[i][1] = Vector3(-3.3, 0, -0.3)
				"trunk": list[i][1] = Vector3(0.1, 0, 2.4)
	return list


func _floor_look() -> Array[Material]:
	match number:
		1: return [Felt.patterned(Felt.Pattern.GINGHAM, Color("cfe0b6"), Color("a9cb95"), 3.0), Felt.patterned(Felt.Pattern.DOTS, Color("f4e6bf"), Color("e5c886"), 3.4)]
		2: return [Felt.patterned(Felt.Pattern.DOTS, Color("b7a0dc"), Color("d3c2ee"), 3.0), Felt.patterned(Felt.Pattern.GINGHAM, Color("f6d9e4"), Color("e9aac5"), 3.0)]
	return [Felt.patterned(Felt.Pattern.GINGHAM, Color("f0b3bb"), Color("dd8798"), 3.0), Felt.patterned(Felt.Pattern.DOTS, Color("f7e3bd"), Color("eec48e"), 3.4)]


func _wall_look() -> Array[Material]:
	match number:
		1: return [Felt.patterned(Felt.Pattern.FLORAL, Color("f6d98f"), Color("ef9a6c"), 2.4, false, Color("fff3d0")), Felt.patterned(Felt.Pattern.STRIPES, Color("7fae6d"), Color("93c07f"), 3.0)]
		2: return [Felt.patterned(Felt.Pattern.DOTS, Color("d0527f"), Color("e27a9d"), 2.6), Felt.patterned(Felt.Pattern.STRIPES, Color("7a4a8e"), Color("8d5da1"), 3.0)]
	return [Felt.patterned(Felt.Pattern.FLORAL, Color("7fc4ba"), Color("a5dacd"), 2.4, false, Color("f8dfa4")), Felt.patterned(Felt.Pattern.STRIPES, Color("4f9691"), Color("5ca39c"), 3.0)]


func _build_floor() -> void:
	var card := Felt.material(Color("bd8d5c"), false)
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.3, 0.12, HALF.y * 2 + 0.3)), card, Vector3(0, -0.24, 0))
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.14, 0.14, HALF.y * 2 + 0.14)), Felt.material(Color("7d4a52"), false), Vector3(0, -0.11, 0))
	var fabrics := _floor_look()
	var wide := HALF.x * 2.0 / 3.0
	for i in 6:
		var part := Node3D.new()
		part.position = Vector3((i % 3 - 1) * wide, 0, -HALF.y / 2 if i < 3 else HALF.y / 2)
		add_child(part)
		Felt.add(part, _cushion(1.0, 0.05), fabrics[(i + i / 3) % 2], Vector3(0, -0.05, 0), Vector3(wide - 0.02, 1, HALF.y - 0.02))
		var hem: Array[Transform3D] = []
		for side: int in [-1, 1]:
			for j in 20:
				hem.append(Transform3D(Basis.IDENTITY, Vector3((j - 9.5) * 0.129, 0.004, side * (HALF.y / 2 - 0.09))))
				hem.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(side * (wide / 2 - 0.09), 0.004, (j - 9.5) * 0.146)))
		Felt.stitches(part, hem, Vector3(0.085, 0.017, 0.02))
		surfaces.append(part)


func _build_walls() -> void:
	var looks := _wall_look()
	var trim := Felt.material(CREAM, false)
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.3, TALL + 0.2, 0.06)), Felt.material(Color("bd8d5c"), false), Vector3(0, TALL / 2 - 0.12, WALL - 0.17))
	for side: int in [-1, 1]:
		var part := Node3D.new()
		part.position = Vector3(side * HALF.x / 2, 0, WALL - 0.05)
		add_child(part)
		Felt.add(part, Felt.box(Vector3(HALF.x, TALL, 0.09)), looks[0], Vector3(0, TALL / 2, -0.01))
		Felt.add(part, Felt.box(Vector3(HALF.x, 0.6, 0.11)), looks[1], Vector3(0, 0.3, 0.0))
		Felt.add(part, Felt.pill(0.035, HALF.x), trim, Vector3(0, 0.62, 0.04), Vector3.ONE, Vector3(0, 0, 90))
		surfaces.append(part)
	Felt.add(self, Felt.pill(0.075, HALF.x * 2 + 0.24), trim, Vector3(0, TALL, WALL - 0.05), Vector3.ONE, Vector3(0, 0, 90))
	var over: Array[Transform3D] = []
	for i in 78:
		over.append(Transform3D(Basis(Vector3.BACK, PI / 2 + 0.25), Vector3((i - 38.5) * 0.102, TALL + 0.005, WALL + 0.032)))
	Felt.stitches(self, over, Vector3(0.12, 0.024, 0.024), CORAL)
