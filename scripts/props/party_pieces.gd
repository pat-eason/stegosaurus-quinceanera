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

var _a: String
var _b: String
var _dark: String
var _pale: String


static func build(id: String, look: int) -> Node3D:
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
	var ring := Felt.hoop(.60, .64)
	ring.rings = 36
	ring.ring_segments = 4
	_put(_a, ring, Vector3(0, .027, 0), Vector3(1, .3, 1))
	_star(Vector3(0, .029, 0), .46, Vector3.ZERO)


## Wavy cloth down to the floor, a runner in the second color and lace on top.
func _make_guest_table() -> void:
	_put(_a, Felt.lathe([Vector2(0, .485), Vector2(.40, .485), Vector2(.43, .46), Vector2(.455, .2), Vector2(.48, .01)], 11, .016, 44), Vector3.ZERO)
	_put(MILK, Felt.lathe([Vector2(0, .5), Vector2(.36, .5), Vector2(.415, .47), Vector2(.425, .36)], 8, .02, 40), Vector3.ZERO)
	for i in 16:
		var a := TAU * i / 16
		_oval(_b, Vector3(sin(a) * .432, .385, cos(a) * .432), Vector3(.05, .05, .05), 0, 6)
	for i in 4: # A place for everybody.
		var a := PI / 2 * i
		_tube(_pale, Vector3(sin(a) * .25, .503, cos(a) * .25), .085, .085, .01, Vector3.ZERO, 14)
		_tube(MILK, Vector3(sin(a) * .25, .509, cos(a) * .25), .058, .058, .008, Vector3.ZERO, 14)


## The woven chair in party clothes, with a bow behind it.
func _make_party_chair() -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			_tube(MILK, Vector3(x * .17, .17, z * .17), .028, .034, .34, Vector3.ZERO, 8)
	_box(MILK, Vector3(0, .345, 0), Vector3(.44, .05, .44))
	_oval(_a, Vector3(0, .385, .01), Vector3(.43, .1, .42), 0, 14)
	for x in [-1, 1]:
		_tube(MILK, Vector3(x * .185, .58, -.195), .032, .028, .5, Vector3.ZERO, 8)
		_oval(_b, Vector3(x * .185, .845, -.195), Vector3(.075, .07, .075))
	_box(MILK, Vector3(0, .77, -.195), Vector3(.36, .07, .04))
	_box(_a, Vector3(0, .6, -.195), Vector3(.40, .15, .07))
	for x in [-1, 1]: # The bow faces whoever comes up behind.
		_oval(_a, Vector3(x * .1, .61, -.255), Vector3(.2, .14, .07), x * 14, 10)
		_box(_a, Vector3(x * .05, .47, -.245), Vector3(.06, .22, .02), x * 9)
	_oval(_b, Vector3(0, .605, -.28), Vector3(.075, .075, .06))


## A long cloth with swags along the front. The cake and the food go on top.
func _make_feast_table() -> void:
	_box(_a, Vector3(0, .26, 0), Vector3(1.9, .5, .76))
	_box(MILK, Vector3(0, .52, 0), Vector3(1.96, .04, .84))
	for face in [-1, 1]:
		for i in 6:
			_oval(MILK, Vector3((i - 2.5) * .318, .47, face * .385), Vector3(.33, .2, .07), 0, 12)
			_flower(Vector3((i - 2.5) * .318 + .159, .475, face * .42), .055, _b) if i < 5 else null
		for i in 13:
			_oval(_pale, Vector3((i - 6) * .155, .03, face * .385), Vector3(.17, .09, .06), 0, 8)
	_box(_b, Vector3(0, .543, 0), Vector3(1.94, .006, .3))
	_sew(Vector3(0, .546, .13), 1.9, 30)
	_sew(Vector3(0, .546, -.13), 1.9, 30)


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
			_tube(_dark, p + Vector3(x * .17, -.25, z * .1), .05, .06, .16, Vector3.ZERO, 9)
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
