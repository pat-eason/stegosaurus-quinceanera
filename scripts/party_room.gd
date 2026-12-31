class_name PartyRoom
extends PlaySet
## The play set as the player has made it: living room or patio, with their
## wallpaper, floor and paper decorations.

## Upper wall, its flowers, and the panel below.
const WALLS := [
	[Color("8ccfc4"), Color("a9ded2"), Color("bfe8dc"), Color("5fb0aa"), Color("6dbcb4")],
	[Color("f6c1c9"), Color("fbdbd9"), Color("fff3dc"), Color("d9708b"), Color("e388a0")],
	[Color("f6d58a"), Color("fbe6b4"), Color("fff3dc"), Color("dd9a3c"), Color("e8ae58")],
	[Color("c7b3e0"), Color("dccff0"), Color("f7dfee"), Color("8367ad"), Color("9680bf")],
]
## Plain, plain light, and the check over the plain.
const FLOORS := [
	[Color("dd7f95"), Color("ecd9b4"), Color("cf6d86")], [Color("6fb3b0"), Color("efe2c4"), Color("4f9a98")],
	[Color("cf8052"), Color("f0dcb6"), Color("b8653c")], [Color("a58cc9"), Color("f0e2cf"), Color("8a6fb4")],
]
const PAPERS := [
	[Color("e2557c"), Color("eda92b"), Color("9272bd"), Color("5aa86a"), Color("dc5f45"), Color("4fa7a3")],
	[Color("e2557c"), Color("f29ab2"), Color("fff0dc")], [Color("eda92b"), Color("dc5f45"), Color("f6d58a")],
	[Color("4fa7a3"), Color("9272bd"), Color("8fd0e6")],
]

var made: Dictionary
## Without balloons, flowers or paper, for while the set is still being built.
var bare := false


static func create(from: Dictionary, only_set := false) -> PartyRoom:
	var room := PartyRoom.new()
	room.made = from
	room.bare = only_set
	return room


func _build_table() -> void:
	pass


func _build_props() -> void:
	pass


func _floor_fabrics() -> Array[Material]:
	var cloth: Array = FLOORS[made.floor]
	return [
		Felt.material(cloth[0], false),
		Felt.patterned(Felt.Pattern.DOTS, cloth[1], cloth[1].lerp(cloth[0], 0.3), 7.0),
		Felt.patterned(Felt.Pattern.GINGHAM, cloth[0].lightened(0.15), cloth[2], 6.0),
		Felt.material(cloth[1], false),
	]


func _wall_fabrics() -> Array[Material]:
	var cloth: Array = WALLS[made.walls]
	return [
		Felt.patterned(Felt.Pattern.FLORAL, cloth[0], cloth[1], 3.4, false, cloth[2]),
		Felt.patterned(Felt.Pattern.STRIPES, cloth[3], cloth[4], 4.0),
	]


func _build_walls() -> void:
	if made.set != "patio":
		super()
		return
	_both_walls(func(wall: Node3D, _which: int) -> void: wall.add_child(SetPiece.garden_wall()))
	Felt.add(self, Felt.pill(0.07, 4.1), Felt.material(CREAM, false), Vector3(-2.05, 0.03, 0), Vector3.ONE, Vector3(90, 0, 0))
	var fountain := SetPiece.fountain()
	fountain.position = tile_center(BigDayRules.FOUNTAIN)
	add_child(fountain)


func _build_window() -> void:
	if made.set != "patio":
		super()


func _build_party() -> void:
	if bare:
		return
	_build_balloons()
	if Party.has(&"decorations") and made.banner == "garland":
		_build_garland()


func _flag_paper(color: Color) -> Material:
	var colors: Array = PAPERS[made.paper]
	# The garland asks for its own six colors in turn; swap in the player's.
	var turn: int = PAPERS[0].find(color)
	return paper(colors[maxi(turn, 0) % colors.size()], made.snips)


## Finished tissue paper with the player's snips cut out.
static func paper(color: Color, snips: Array, done := true) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cut_paper.gdshader")
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"fibers", Felt.fibers())
	mat.set_shader_parameter(&"trimmed", done)
	mat.set_shader_parameter(&"flutter", 0.02 if done else 0.0)
	snip(mat, snips)
	return mat


static func snip(mat: ShaderMaterial, snips: Array) -> void:
	var cuts := PackedVector3Array()
	for one: Array in snips:
		cuts.append(Vector3(CraftRules.CUTS.find(StringName(one[0])), one[1], one[2]))
	cuts.resize(CraftRules.SNIPS)
	mat.set_shader_parameter(&"snips", cuts)
	mat.set_shader_parameter(&"count", snips.size())


## Mamá's banner on its own two posts, a tile long, running along X.
static func banner(from: Dictionary) -> Node3D:
	var node := Node3D.new()
	var wood := Felt.material(Color("c98a4b"), false)
	for side: int in [-1, 1]:
		Felt.add(node, Felt.pill(0.03, 1.06), wood, Vector3(0.47 * side, 0.53, 0))
		Felt.add(node, Felt.ball(0.055), Felt.material(GOLD, false), Vector3(0.47 * side, 1.08, 0))
		Felt.add(node, Felt.tube(0.12, 0.09, 0.05), wood, Vector3(0.47 * side, 0.025, 0))
	Felt.add(node, Felt.pill(0.014, 0.96), Felt.material(CREAM, false), Vector3(0, 0.99, 0), Vector3.ONE, Vector3(0, 0, 90))
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(0.88, 0.7)
	sheet.subdivide_depth = 4
	Felt.add(node, sheet, paper(PAPERS[from.paper][0], from.snips), Vector3(0, 0.63, 0))
	return node
