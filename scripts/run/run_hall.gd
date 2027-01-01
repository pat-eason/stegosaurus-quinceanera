class_name RunHall
extends Hall
## The same hall, cleaned out: only the windows and the door stay. Its floor is
## 48 patches and its wall 16, and every one can be a different fabric.

const WIDE := 8
const DEEP := 6
const FLOOR := WIDE * DEEP
const WALLS := WIDE * 2 # The upper row first, then the panels below the rail.
const PLAIN := 0
const PLAIN_LOW := 1
## Name, pattern, cloth, print, scale, and a third color for flowers.
const FABRICS := [
	["Plain cotton", Felt.Pattern.GINGHAM, "f7ead0", "f1dfbd", 3.0, ""],
	["Plain linen", Felt.Pattern.STRIPES, "e9d7b6", "e3cda6", 3.0, ""],
	["Rosa gingham", Felt.Pattern.GINGHAM, "f8b8cb", "e8759b", 3.0, ""],
	["Marigold dots", Felt.Pattern.DOTS, "ffc34d", "fff0c4", 3.2, ""],
	["Garden floral", Felt.Pattern.FLORAL, "7fc4ba", "a5dacd", 2.4, "f8dfa4"],
	["Jade stripes", Felt.Pattern.STRIPES, "3f9990", "5bb3a6", 3.0, ""],
	["Lilac dots", Felt.Pattern.DOTS, "b99be0", "e6d8f8", 3.0, ""],
	["Sky gingham", Felt.Pattern.GINGHAM, "bfe3f2", "7fbfdc", 3.0, ""],
	["Tomato stripes", Felt.Pattern.STRIPES, "e0533f", "f58a6c", 3.0, ""],
	["Night floral", Felt.Pattern.FLORAL, "5b3788", "7d58a8", 2.4, "ffb52b"],
	["Peach floral", Felt.Pattern.FLORAL, "ffd0ac", "f5a583", 2.4, "fff3d0"],
	["Leaf gingham", Felt.Pattern.GINGHAM, "d3e6b0", "9dc77f", 3.0, ""],
	["Berry dots", Felt.Pattern.DOTS, "c23c74", "f3a6c4", 2.8, ""],
	["Milk dots", Felt.Pattern.DOTS, "fff6e3", "f08aa6", 3.4, ""],
	["Ocean stripes", Felt.Pattern.STRIPES, "256d94", "4d97bd", 3.0, ""],
	["Lemon stripes", Felt.Pattern.STRIPES, "ffe58f", "fff5cc", 3.0, ""],
	["Coral floral", Felt.Pattern.FLORAL, "f47d68", "fa9d86", 2.4, "fff0d2"],
	["Mint dots", Felt.Pattern.DOTS, "a8dec6", "f2fbef", 3.2, ""],
]

var floors: Array[int] = []
var walls: Array[int] = []
## Every [node, kind] somebody could sneeze on.
var flowers: Array[Array] = []
## Every [node, kind] in it.
var things: Array[Array] = []

var _floor_parts: Array[MeshInstance3D] = []
var _wall_parts: Array[MeshInstance3D] = []


static func fabric(which: int) -> Material:
	var of: Array = FABRICS[which]
	if of[5] != "":
		return Felt.patterned(of[1], Color(of[2]), Color(of[3]), of[4], false, Color(of[5]))
	return Felt.patterned(of[1], Color(of[2]), Color(of[3]), of[4])


static func plain_floor() -> Array[int]:
	var all: Array[int] = []
	for i in FLOOR:
		all.append(PLAIN)
	return all


static func plain_walls() -> Array[int]:
	var all: Array[int] = []
	for i in WALLS:
		all.append(PLAIN if i < WIDE else PLAIN_LOW)
	return all


## The hall from a save, with everything in it when furnished.
static func open(saved: Dictionary, furnished := true) -> RunHall:
	var hall := RunHall.new()
	hall.floors = plain_floor()
	hall.walls = plain_walls()
	for pair: Array in [["floor", hall.floors], ["walls", hall.walls]]:
		var list: Array = saved.get(pair[0], [])
		for i in mini(list.size(), pair[1].size()):
			pair[1][i] = clampi(int(list[i]), 0, FABRICS.size() - 1)
	if furnished:
		var nodes := {}
		var list: Array = saved.get("things", [])
		if list.is_empty():
			list = built_in()
		for one: Array in list:
			if Things.every(one[1]).has(one[2]):
				nodes[int(one[0])] = Things.make(one[1], one[2], int(one[3]))
		for one: Array in list:
			if not nodes.has(int(one[0])):
				continue
			var under: Node3D = nodes.get(int(one[8]), hall)
			var turn := int(one[7])
			for other: Array in list:
				if int(other[0]) == int(one[8]):
					turn -= int(other[7])
			var node: Node3D = nodes[int(one[0])]
			node.transform = Transform3D(Basis(Vector3.UP, turn * PI / 4), Vector3(one[4], one[5], one[6]))
			under.add_child(node)
			hall.things.append([node, one[2]])
			if one[2] in HallRules.FLOWERS:
				hall.flowers.append([node, one[2]])
	return hall


## The windows and the door, as they are saved.
static func built_in() -> Array:
	var list := []
	for piece: Array in FURNITURE:
		if piece[0] in FIXED:
			list.append([list.size(), "hall", piece[0], 0, piece[1].x, piece[1].y, piece[1].z, piece[2], -1])
	return list


func _init() -> void:
	floors = plain_floor()
	walls = plain_walls()


func _build_floor() -> void:
	var card := Felt.material(Color("bd8d5c"), false)
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.3, 0.12, HALF.y * 2 + 0.3)), card, Vector3(0, -0.24, 0))
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.14, 0.14, HALF.y * 2 + 0.14)), Felt.material(Color("7d4a52"), false), Vector3(0, -0.11, 0))
	var tile := _cushion(0.985, 0.05)
	var seams: Array[Transform3D] = []
	for i in FLOOR:
		var at := Vector3(i % WIDE - 3.5, 0, i / WIDE - 2.5)
		_floor_parts.append(Felt.add(self, tile, fabric(floors[i]), at - Vector3(0, 0.05, 0)))
		for j in 7:
			if i % WIDE < WIDE - 1:
				seams.append(Transform3D(Basis(Vector3.UP, PI / 2) if j % 2 else Basis(Vector3.UP, PI / 2), at + Vector3(0.5, 0.004, -0.42 + j * 0.14)))
			if i / WIDE < DEEP - 1:
				seams.append(Transform3D(Basis.IDENTITY, at + Vector3(-0.42 + j * 0.14, 0.004, 0.5)))
	Felt.stitches(self, seams, Vector3(0.085, 0.017, 0.02))


func _build_walls() -> void:
	var trim := Felt.material(CREAM, false)
	Felt.add(self, Felt.box(Vector3(HALF.x * 2 + 0.3, TALL + 0.2, 0.06)), Felt.material(Color("bd8d5c"), false), Vector3(0, TALL / 2 - 0.12, WALL - 0.17))
	for i in WALLS:
		var low := i >= WIDE
		var x := i % WIDE - 3.5
		_wall_parts.append(Felt.add(self, Felt.box(Vector3(0.996, 0.6 if low else TALL - 0.6, 0.11 if low else 0.09)), fabric(walls[i]),
			Vector3(x, 0.3 if low else 0.6 + (TALL - 0.6) / 2, WALL - (0.05 if low else 0.06))))
	Felt.add(self, Felt.pill(0.035, HALF.x * 2), trim, Vector3(0, 0.62, WALL - 0.01), Vector3.ONE, Vector3(0, 0, 90))
	Felt.add(self, Felt.pill(0.075, HALF.x * 2 + 0.24), trim, Vector3(0, TALL, WALL - 0.05), Vector3.ONE, Vector3(0, 0, 90))
	var over: Array[Transform3D] = []
	for i in 78:
		over.append(Transform3D(Basis(Vector3.BACK, PI / 2 + 0.25), Vector3((i - 38.5) * 0.102, TALL + 0.005, WALL + 0.032)))
	Felt.stitches(self, over, Vector3(0.12, 0.024, 0.024), CORAL)


## Sews a fabric onto one patch. True if it was a different one before.
func sew(on_wall: bool, i: int, which: int, bounce := true) -> bool:
	var list := walls if on_wall else floors
	if list[i] == which:
		return false
	list[i] = which
	var part := (_wall_parts if on_wall else _floor_parts)[i]
	part.material_override = fabric(which)
	if bounce and not Party.settings.calm:
		var rest := Vector3.ONE
		part.scale = Vector3(1, 1, 1.6) if on_wall else Vector3(1.0, 1.9, 1.0)
		part.create_tween().tween_property(part, "scale", rest, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return true
