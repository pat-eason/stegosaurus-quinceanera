class_name PartyPieces
extends HallThings
## The big pieces a quinceañera is built from. The ones that stand on the floor
## fill whole squares of the hall, because the guests sit and stand by them.
## Every piece comes in the four colorways that the small decorations use.

const PIECES := {
	"dance_floor": {"name": "Dance floor", "where": "floor", "size": Vector3(2.94, .03, 2.94), "squares": Vector2i(3, 3), "top": 0.0},
	"guest_table": {"name": "Guest table", "where": "floor", "size": Vector3(.98, .5, .98), "squares": Vector2i(1, 1), "top": .5},
	"party_chair": {"name": "Party chair", "where": "floor", "size": Vector3(.5, .85, .5), "squares": Vector2i(1, 1), "top": 0.0},
	"feast_table": {"name": "Feast table", "where": "floor", "size": Vector3(1.96, .54, .84), "squares": Vector2i(2, 1), "top": .54},
	"flower_column": {"name": "Flower column", "where": "floor", "size": Vector3(.62, 1.25, .62), "squares": Vector2i(1, 1), "top": 0.0},
	"pinata_star": {"name": "Star piñata", "where": "ceiling", "size": Vector3(.9, 1.0, .36), "top": 0.0},
	"pinata_dino": {"name": "Dino piñata", "where": "ceiling", "size": Vector3(1.0, 1.0, .4), "top": 0.0},
	"pinata_heart": {"name": "Heart piñata", "where": "ceiling", "size": Vector3(.66, .95, .34), "top": 0.0},
	"paper_lanterns": {"name": "Paper lanterns", "where": "ceiling", "size": Vector3(1.5, .72, .4), "top": 0.0},
}

static var _bead := _round_bead()

var _a: String
var _b: String
var _dark: String
var _pale: String


static func _round_bead() -> SphereMesh:
	var ball := Felt.ball(1.0)
	ball.radial_segments = 8
	ball.rings = 4
	return ball


static func build(id: String, look: int) -> Node3D:
	if Plush.has(id):
		return Plush.make(id, look)
	var kit := PartyPieces.new()
	var colors: Array = Decor.PALETTES[look % 4]
	kit._a = colors[0]
	kit._b = colors[1]
	kit._dark = colors[2]
	kit._pale = colors[3]
	kit.part.name = id
	kit.call("_make_" + id)
	Felt.merge(kit.part)
	return kit.part


## Nine quilted squares and a satin hem. Her mark is the star in the middle.
func _make_dance_floor() -> void:
	_box(_dark, Vector3(0, .008, 0), Vector3(2.94, .016, 2.94))
	for i in 36:
		var at := Vector3((i % 6 - 2.5) * .47, .018, (i / 6 - 2.5) * .47)
		_box(_pale if (i + i / 6) % 2 else MILK, at, Vector3(.462, .016, .462))
	for side in 4:
		var turn := Basis(Vector3.UP, PI / 2 * side)
		for i in 22:
			var stitch := _put(_b, Felt.box(Vector3(.075, .012, .022)), turn * Vector3((i - 10.5) * .131, .02, 1.443))
			stitch.rotation.y = PI / 2 * side
	_running(Vector3(0, .03, 0), .548, 38, Vector3(.055, .012, .021), _dark)
	var ring := Felt.hoop(.60, .64)
	ring.rings = 36
	ring.ring_segments = 4
	_put(_a, ring, Vector3(0, .027, 0), Vector3(1, .3, 1))
	_star(Vector3(0, .029, 0), .46, Vector3.ZERO)


## Dressed like the birthday girl: satin to the floor, a gold tier, net at the
## hem, and a wool top whipped around the edge.
func _make_guest_table() -> void:
	var round_edge := Finery.edge(Vector2(.40, .40), .40, 132)
	Finery.skirt(part, "tulle", Color(_pale), round_edge, .30, .012, .105, 22, .016)
	Finery.skirt(part, "satin", Color(_a), round_edge, .475, .094, .075, 11, .02)
	Finery.skirt(part, "satin", Color(_b), round_edge, .48, .19, .07, 11, .016, 6, .094)
	Finery.hem_sequins(part, round_edge, .48, .19, .07, 11, .016, 6, .094, 2, .015)
	_put(MILK, Felt.lathe([Vector2(0, .507), Vector2(.36, .507), Vector2(.405, .497), Vector2(.425, .465), Vector2(.42, .44)], 0, 0, 40), Vector3.ZERO)
	Felt.stitch_ring(part, Vector3(0, .482, 0), .421, 36, Vector3(.05, .012, .012), true, Color(_a))
	for i in 6: # Blossoms where the swags are caught up.
		var turn := Basis(Vector3.UP, TAU * i / 6.0 + PI / 2)
		_blossom(turn * Vector3(0, .445, .445), .052, _pale if i % 2 else _a, turn)
	Felt.stitch_ring(part, Vector3(0, .509, 0), .365, 32, Vector3(.039, .012, .017), false, Color(_a))
	for i in 4: # A place for everybody.
		var a := PI / 2 * i
		_tube(_pale, Vector3(sin(a) * .25, .511, cos(a) * .25), .085, .085, .01, Vector3.ZERO, 14)
		_oval(MILK, Vector3(sin(a) * .25, .517, cos(a) * .25), Vector3(.139, .018, .139))
		_oval(_a, Vector3(sin(a) * .25, .528, cos(a) * .25), Vector3(.039, .014, .039))


## Five felt petals and a gold bead, facing whichever way it's turned.
func _blossom(at: Vector3, r: float, c: String, turn := Basis.IDENTITY) -> void:
	for i in 5:
		var a := TAU * i / 5
		var petal := _put(c, _bead, at + turn * Vector3(-sin(a), cos(a), 0) * r * .62)
		petal.basis = turn * Basis(Vector3.BACK, a) * Basis.from_scale(Vector3(.82, 1.0, .42) * r)
	Finery.sequins(part, [at + turn * Vector3(0, 0, .24 * r)], r * .34)


## A plump cushion, whipped all around, and a satin bow behind it.
func _make_party_chair() -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			_tube(MILK, Vector3(x * .17, .16, z * .17), .034, .042, .32, Vector3.ZERO, 10)
			_oval(MILK, Vector3(x * .17, .03, z * .17), Vector3(.095, .06, .095), 0, 10)
	_oval(MILK, Vector3(0, .335, 0), Vector3(.49, .09, .49), 0, 18)
	_oval(_a, Vector3(0, .385, .01), Vector3(.47, .15, .46), 0, 20)
	Felt.stitch_ring(part, Vector3(0, .385, .01), .231, 24, Vector3(.045, .011, .011), true)
	for x in [-1, 1]:
		_tube(MILK, Vector3(x * .185, .58, -.195), .038, .034, .5, Vector3.ZERO, 10)
		Finery.sequins(part, [Vector3(x * .185, .85, -.195)], .042)
	_oval(MILK, Vector3(0, .79, -.195), Vector3(.42, .11, .08), 0, 14)
	_oval(_a, Vector3(0, .61, -.19), Vector3(.40, .27, .11), 0, 16)
	_blossom(Vector3(0, .619, -.132), .071, _pale)
	for i in 18:
		var a := TAU*i/18
		_box(MILK, Vector3(.169*sin(a), .61+.108*cos(a), -.16), Vector3(.012, .032, .014), 18-rad_to_deg(a))
	Finery.bow(part, Vector3(0, .66, -.25), .25, Color(_b), Vector3(0, 180, 0))


## A long satin cloth with a gold tier caught up in swags. The cake and the food
## go on top.
func _make_feast_table() -> void:
	var long_edge := Finery.edge(Vector2(.915, .355), .07, 300)
	Finery.skirt(part, "tulle", Color(_pale), long_edge, .30, .012, .10, 50, .015)
	Finery.skirt(part, "satin", Color(_a), long_edge, .50, .095, .06, 26, .018)
	Finery.skirt(part, "satin", Color(_b), long_edge, .51, .22, .066, 26, .014, 14, .112)
	Finery.hem_sequins(part, long_edge, .51, .22, .066, 26, .014, 14, .112, 2, .015)
	_put(MILK, _pad(Vector3(1.92, .055, .80)), Vector3(0, .513, 0))
	var whip: Array[Transform3D] = []
	for face in [-1, 1]:
		for i in 38:
			whip.append(Transform3D(Basis(Vector3.BACK, PI / 2 + .3), Vector3((i - 18.5) * .049, .513, face * .402)))
	Felt.stitches(part, whip, Vector3(.05, .012, .012), Color(_a))
	for x in [-1, 1]:
		Finery.bow(part, Vector3(x * .84, .44, .445), .17, Color(_pale))
		_blossom(Vector3(x * .28, .45, .44), .06, _pale)
	_blossom(Vector3(0, .45, .445), .075, _a)
	_soft(_b, Vector3(0, .543, 0), Vector3(1.86, .006, .3))
	_sew(Vector3(0, .546, .13), 1.82, 30)
	_sew(Vector3(0, .546, -.13), 1.82, 30)
	var centers: Array[Vector3] = []
	for i in 7:
		var at := Vector3((i-3)*.247, .549, 0)
		for j in 5:
			var a := TAU*j/5
			_oval(_a if i%2 else MILK, at+Vector3(sin(a), 0, cos(a))*.046, Vector3(.068, .013, .068))
		centers.append(at+Vector3.UP*.009)
	Finery.sequins(part, centers, .022)


## A box with soft edges.
static func _pad(size: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := Finery.edge(Vector2(size.x, size.z) / 2.0, .07, 60)
	var rings := [[0.0, .5], [.94, .5], [.985, .38], [1.0, 0.0], [.985, -.38]]
	for ring: Array in rings:
		for i in 61:
			var p := rim[i % 60]
			var inset: Vector2 = p * (1.0 - ring[0])
			tool.add_vertex(Vector3(p.x - inset.x, ring[1] * size.y, p.y - inset.y))
	for row in range(1, rings.size()):
		for i in range(1, 61):
			var k := row * 61 + i
			for index: int in [k - 62, k - 1, k - 61, k - 61, k - 1, k]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


func _make_flower_column() -> void:
	_put(MILK, Felt.lathe([Vector2(0, .78), Vector2(.17, .78), Vector2(.17, .73), Vector2(.1, .69), Vector2(.09, .14), Vector2(.18, .08), Vector2(.2, 0)], 9, .006, 36), Vector3.ZERO)
	for i in 5:
		var a := TAU * i / 5 + .3
		_oval("428663", Vector3(sin(a) * .19, .84, cos(a) * .19), Vector3(.22, .1, .22), 0, 8)
	for i in 14:
		var up := float(i) / 13.0
		var a := i * 2.4
		var wide := .25 * sqrt(1.0 - up * up * .85)
		_oval([_a, _b, _pale][i % 3], Vector3(sin(a) * wide, .88 + up * .24, cos(a) * wide), Vector3(.2, .17, .2), 0, 9)
		_oval(GOLD, Vector3(sin(a) * wide * 1.35, .9 + up * .27, cos(a) * wide * 1.35), Vector3(.055, .055, .055), 0, 6)
	Finery.bow(part, Vector3(0, .66, .12), .2, Color(_b))


func _thread(long: float, x := 0.0) -> void:
	_tube(MILK, Vector3(x, -long / 2, 0), .009, .009, long, Vector3.ZERO, 5)


func _make_pinata_star() -> void:
	_thread(.35)
	var p := Vector3(0, -.62, 0)
	_oval(_a, p, Vector3(.39, .39, .34), 0, 14)
	for i in 7:
		var a := TAU * i / 7
		var d := Vector3(-sin(a), cos(a), 0)
		var c: String = [_b, _dark, _pale, _b, _a, _pale, _dark][i]
		_tube(c, p + d * .28, .1, .012, .28, Vector3(0, 0, rad_to_deg(a)), 10)
		_tube(MILK, p + d * .235, .081, .068, .034, Vector3(0, 0, rad_to_deg(a)), 10)
		for j in [-1, 1]:
			_box(_b if j == 1 else _a, p + d * .42 + Vector3(j * .03, -.07, .008), Vector3(.028, .16, .016), j * 19)
	_flower(p + Vector3(0, 0, .167), .139, GOLD)
	_stud(p+Vector3(0, 0, .201), .046, MILK)


## A very round relative who has no idea what a piñata is for.
func _make_pinata_dino() -> void:
	_thread(.34)
	var p := Vector3(0, -.62, 0)
	for i in 4: # Rows of paper fringe.
		_oval([_a, _pale][i % 2], p + Vector3(0, .12 - i * .085, 0), Vector3(.62 - absf(i - 1.4) * .09, .17, .38), 0, 14)
	_oval(_a, p + Vector3(-.38, .13, 0), Vector3(.25, .21, .2), 0, 12)
	_oval(_a, p + Vector3(-.28, .03, 0), Vector3(.22, .2, .2), -30, 10)
	for i in 3:
		_oval(_a, p + Vector3(.29 + i * .085, -.01 + i * .045, 0), Vector3(.2 - i * .045, .15 - i * .035, .15 - i * .03), 25, 9)
	for i in 5:
		_oval(_b, p + Vector3((i - 2) * .115, .24 - absf(i - 2) * .035, 0), Vector3(.12, .2 - absf(i - 2) * .03, .05), -(i - 2) * 9, 6)
	for x in [-1, 1]:
		for z in [-1, 1]:
			_hank(_dark, p + Vector3(x * .17, -.25, z * .1), Vector3(.117, .16, .12), x*8)
	_sew(p+Vector3(0, .038, .19), .32, 8)
	for z in [-1, 1]:
		_oval(MILK, p + Vector3(-.42, .18, z * .08), Vector3(.085, .085, .05), 0, 10)
		_oval("2b1a2c", p + Vector3(-.43, .172, z * .105), Vector3(.04, .04, .02), 0, 8)


func _make_pinata_heart() -> void:
	_thread(.32)
	var shape := PackedVector2Array()
	for i in 28:
		var t := TAU * i / 28.0
		shape.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * .0175)
	for i in 3:
		var small := PackedVector2Array()
		for point in shape:
			small.append(point * (1.0 - i * .24))
		_put([_a, _pale, _b][i], Cutout.extrude(small, .22 + i * .045), Vector3(0, -.6, -.11 - i * .0225), Vector3.ONE, FACE)
	_stud(Vector3(0, -.59, .16), .058, MILK)
	for x in range(-2, 3):
		_box([_b, _pale, _a][absi(x)], Vector3(x * .05, -.92, 0), Vector3(.03, .16, .016), x * 7)


func _make_paper_lanterns() -> void:
	for i in 3:
		var x := (i - 1) * .5
		var long: float = [.24, .36, .2][i]
		_thread(long, x)
		var p := Vector3(x, -long - .16, 0)
		_oval([_a, _b, _pale][i], p, Vector3(.38, .32, .38), 0, 14)
		for j in 3:
			var hoop := Felt.hoop(.17 - absf(j - 1) * .035, .182 - absf(j - 1) * .035)
			hoop.rings = 18
			hoop.ring_segments = 4
			_put(MILK, hoop, p + Vector3(0, (j - 1) * .085, 0))
		_tube(GOLD, p + Vector3(0, .16, 0), .06, .06, .03, Vector3.ZERO, 10)
		_tube(GOLD, p - Vector3(0, .16, 0), .06, .06, .03, Vector3.ZERO, 10)
		_box(_dark, p - Vector3(0, .23, 0), Vector3(.02, .12, .02))
