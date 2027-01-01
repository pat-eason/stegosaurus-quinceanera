class_name Decor
extends RefCounted

const LIST := {
	"rug_round": {"name": "Rosette rug", "where": "floor", "size": Vector3(1.6, 0.024, 1.6), "top": 0.0},
	"rug_long": {"name": "Fiesta runner", "where": "floor", "size": Vector3(2.2, 0.026, 0.9), "top": 0.0},
	"marigold_pot": {"name": "Marigolds", "where": "floor", "size": Vector3(0.667, 0.658, 0.651), "top": 0.0},
	"cactus": {"name": "Party cactus", "where": "floor", "size": Vector3(0.535, 0.945, 0.409), "top": 0.0},
	"balloons": {"name": "Balloon bunch", "where": "floor", "size": Vector3(0.804, 1.467, 0.567), "top": 0.0},
	"candle_stand": {"name": "Tall candle", "where": "floor", "size": Vector3(0.372, 1.091, 0.372), "top": 0.0},
	"gift_big": {"name": "Big present", "where": "floor", "size": Vector3(0.602, 0.669, 0.525), "top": 0.0},
	"gift_pile": {"name": "Little surprises", "where": "floor", "size": Vector3(0.789, 0.719, 0.604), "top": 0.0},
	"stool": {"name": "Button stool", "where": "floor", "size": Vector3(0.54, 0.44, 0.54), "top": 0.44},
	"lantern_stand": {"name": "Lantern tree", "where": "floor", "size": Vector3(0.85, 1.464, 0.389), "top": 0.0},
	"guitar": {"name": "Guitar", "where": "floor", "size": Vector3(0.418, 0.984, 0.377), "top": 0.0},
	"plush_dino": {"name": "Cuddle buddy", "where": "floor", "size": Vector3(0.816, 0.938, 0.667), "top": 0.0},
	"petal_path": {"name": "Petal trail", "where": "floor", "size": Vector3(1.4, 0.016, 0.5), "top": 0.0},
	"flower_arch": {"name": "Flower arch", "where": "floor", "size": Vector3(2.0, 1.9, 0.376), "top": 0.0},
	"side_table": {"name": "Sunburst table", "where": "floor", "size": Vector3(0.81, 0.64, 0.81), "top": 0.64},
	"cushion_pile": {"name": "Comfy cushions", "where": "floor", "size": Vector3(0.763, 0.457, 0.643), "top": 0.0},
	"vase": {"name": "Garden roses", "where": "table", "size": Vector3(0.508, 0.509, 0.513), "top": 0.0},
	"cake_tower": {"name": "XV cake", "where": "table", "size": Vector3(0.484, 0.6, 0.484), "top": 0.0},
	"cupcakes": {"name": "Cupcake carousel", "where": "table", "size": Vector3(0.496, 0.407, 0.51), "top": 0.0},
	"pan_dulce": {"name": "Conchas", "where": "table", "size": Vector3(0.496, 0.154, 0.51), "top": 0.0},
	"candles": {"name": "Candle trio", "where": "table", "size": Vector3(0.341, 0.375, 0.318), "top": 0.0},
	"photo_frame": {"name": "Baby Estela", "where": "table", "size": Vector3(0.351, 0.349, 0.301), "top": 0.0},
	"tiara_cushion": {"name": "Estela’s tiara", "where": "table", "size": Vector3(0.475, 0.301, 0.404), "top": 0.0},
	"heels_box": {"name": "First heels", "where": "table", "size": Vector3(0.515, 0.263, 0.403), "top": 0.0},
	"teacups": {"name": "Tea for two", "where": "table", "size": Vector3(0.543, 0.159, 0.317), "top": 0.0},
	"doily": {"name": "Lace doily", "where": "table", "size": Vector3(0.499, 0.012, 0.504), "top": 0.0},
	"jar_lights": {"name": "Firefly jar", "where": "table", "size": Vector3(0.316, 0.431, 0.339), "top": 0.0},
	"music_box": {"name": "Tiny dancer", "where": "table", "size": Vector3(0.372, 0.456, 0.388), "top": 0.0},
	"punch_cups": {"name": "Punch pyramid", "where": "table", "size": Vector3(0.442, 0.347, 0.402), "top": 0.0},
	"bouquet": {"name": "Hand-tied bouquet", "where": "table", "size": Vector3(0.482, 0.438, 0.457), "top": 0.0},
	"last_doll": {"name": "The last doll", "where": "table", "size": Vector3(0.324, 0.476, 0.328), "top": 0.0},
	"candy_jar": {"name": "Sweet treats", "where": "table", "size": Vector3(0.355, 0.431, 0.339), "top": 0.0},
	"papel_picado": {"name": "Papel picado", "where": "wall", "size": Vector3(1.8, 0.374, 0.076), "top": 0.0},
	"marigold_garland": {"name": "Marigold garland", "where": "wall", "size": Vector3(1.8, 0.319, 0.044), "top": 0.0},
	"xv_medallion": {"name": "XV rosette", "where": "wall", "size": Vector3(0.65, 0.676, 0.041), "top": 0.0},
	"flower_hoop": {"name": "Flower hoop", "where": "wall", "size": Vector3(0.77, 0.742, 0.058), "top": 0.0},
	"photo_string": {"name": "Family photos", "where": "wall", "size": Vector3(1.4, 0.414, 0.061), "top": 0.0},
	"fairy_lights": {"name": "Firefly lights", "where": "wall", "size": Vector3(1.8, 0.338, 0.038), "top": 0.0},
	"ribbon_swag": {"name": "Satin bows", "where": "wall", "size": Vector3(1.8, 0.388, 0.069), "top": 0.0},
	"paper_fans": {"name": "Paper fans", "where": "wall", "size": Vector3(1.12, 0.753, 0.079), "top": 0.0},
	"sun_mirror": {"name": "Sun mirror", "where": "wall", "size": Vector3(0.78, 0.78, 0.034), "top": 0.0},
	"dino_banner": {"name": "Estela’s banner", "where": "wall", "size": Vector3(0.8, 0.731, 0.041), "top": 0.0},
	"wall_quilt": {"name": "Memory quilt", "where": "wall", "size": Vector3(1.12, 0.85, 0.052), "top": 0.0},
}

const PALETTES := [
	["ee3871", "ffac12", "a21f51", "ff927a"],
	["078f93", "ff6356", "125573", "7cded0"],
	["a377db", "75deae", "663e95", "ffc1e0"],
	["fff0c8", "edaa25", "a95730", "ffba89"],
]
const MILK := "fff6db"
const HONEY := "ffb321"
const LEAF := "428663"
const PEA := "93c568"
const INK := "452437"
const WOOD := "954332"
const PINK := "f4568f"

var a: String
var b: String
var dark: String
var pale: String
var look: int
var root := Node3D.new()
var base := Node3D.new()
var cloth := {}
static var _glow: StandardMaterial3D
static var _papers := {}


static func make(id: StringName, look := 0) -> Node3D:
	if Plush.has(id):
		return Plush.make(id, look)
	var kit := Decor.new()
	return kit._build(String(id), look % 4)


func _build(id: String, style: int) -> Node3D:
	look = style
	a = PALETTES[style][0]
	b = PALETTES[style][1]
	dark = PALETTES[style][2]
	pale = PALETTES[style][3]
	root.add_child(base)
	# Work in millimetres until the seams are joined.
	match LIST[id].where:
		"floor": _floor(id)
		"table": _table(id)
		"wall": _wall(id)
	base.scale = Vector3.ONE * 0.001
	Felt.merge(root)
	base.free()
	_align(id)
	return root


func _align(id: String) -> void:
	# Centre the fastening plane, even on asymmetric swags.
	var bounds: AABB = root.get_child(0).get_aabb()
	for mesh: MeshInstance3D in root.get_children():
		bounds = bounds.merge(mesh.get_aabb())
	var info: Dictionary = LIST[id]
	var scale := Vector3.ONE
	var offset := Vector3.DOWN * bounds.position.y
	if info.where == "wall":
		offset = -bounds.get_center()
		offset.z = -bounds.position.z
		scale.x = info.size.x / bounds.size.x
	elif id in ["rug_round", "rug_long", "petal_path", "flower_arch"]:
		scale.x = info.size.x / bounds.size.x
		if id == "flower_arch":
			scale.y = info.size.y / bounds.size.y
		else:
			scale.z = info.size.z / bounds.size.z
	if info.top > 0:
		scale.y = info.top / bounds.size.y
	for mesh: MeshInstance3D in root.get_children():
		mesh.scale = scale
		mesh.position = offset * scale


func _group(p: Node3D, at: Vector3, roll := 0.0, tilt := 0.0, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	p.add_child(g)
	g.position = at
	g.rotation_degrees = Vector3(tilt, yaw, roll)
	return g


func _mat(c: String) -> Material:
	if c == "light":
		if not _glow:
			_glow = StandardMaterial3D.new()
			_glow.albedo_color = Color("ffda72")
			_glow.emission_enabled = true
			_glow.emission = Color("ffb533")
			_glow.emission_energy_multiplier = 1.7
		return _glow
	if not cloth.has(c):
		cloth[c] = Felt.material(Color(c), false)
	return cloth[c]


func _box(p: Node3D, c: String, at: Vector3, size: Vector3, roll := 0.0) -> void:
	Felt.add(p, Felt.box(size), _mat(c), at, Vector3.ONE, Vector3.BACK * roll)


func _egg(p: Node3D, c: String, at: Vector3, radii: Vector3, roll := 0.0, sides := 8) -> void:
	var mesh := Felt.ball(1)
	mesh.radial_segments = sides
	mesh.rings = 1 if sides <= 6 else (2 if sides <= 8 else (3 if sides < 20 else 11))
	Felt.add(p, mesh, _mat(c), at, radii, Vector3.BACK * roll)


func _tube(p: Node3D, c: String, at: Vector3, r: float, h: float, rim := -1.0, sides := 12) -> void:
	var mesh := Felt.tube(r, r if rim < 0 else rim, h)
	mesh.radial_segments = sides
	mesh.rings = 0
	Felt.add(p, mesh, _mat(c), at)


func _line(p: Node3D, c: String, start: Vector3, end: Vector3, width: float) -> void:
	var dir := end - start
	var m := Felt.tube(width, width, dir.length())
	m.radial_segments = 5
	m.rings = 0
	var node := Felt.add(p, m, _mat(c), (start + end) / 2)
	node.quaternion = Quaternion(Vector3.UP, dir.normalized())


func _spin(p: Node3D, c: String, profile: Array[int], waves := 0, depth := 0, sides := 16) -> void:
	var points: Array[Vector2] = []
	for i in range(0, profile.size(), 2):
		points.append(Vector2(profile[i], profile[i + 1]))
	Felt.add(p, Felt.lathe(points, waves, depth, sides), _mat(c))


func _around(i: int, count: int, r: float, y := 0.0) -> Vector3:
	var t := TAU * i / count
	return Vector3(sin(t) * r, y, cos(t) * r)


func _seam(p: Node3D, r: float, y: float, n: int, w: float, c := MILK) -> void:
	for i in n:
		var stitch := _group(p, _around(i, n, r, y), 0, 0, 360.0 * i / n)
		_box(stitch, c, Vector3.ZERO, Vector3(w * 2.6, w, w))


func _flower(p: Node3D, at: Vector3, r: float, c: String, heart := HONEY, tilt := 60.0) -> void:
	var f := _group(p, at, 0, tilt)
	f.scale = Vector3.ONE * r / 100
	_spin(f, c, [0, 32, 65, 28, 88, 0, 59, -24, 0, -25], 6, 23, 18)
	_tube(f, heart, Vector3.UP * 34, 33, 17, 28, 8)


func _bow(p: Node3D, at: Vector3, r: float, c: String, knot: String) -> void:
	var g := _group(p, at, -6)
	g.scale = Vector3.ONE * r / 100
	for s: int in [-1, 1]:
		_egg(g, c, Vector3(s * 47, 10, 0), Vector3(55, 37, 23), s * 19)
		_box(g, c, Vector3(s * 30, -37, -7), Vector3(31, 83, 14), s * 31)
	_egg(g, knot, Vector3(0, 0, 15), Vector3(25, 27, 22))


func _xv(p: Node3D, at: Vector3, scale: float, c: String) -> void:
	var g := _group(p, at)
	g.scale = Vector3.ONE * scale
	for s: int in [-1, 1]:
		_box(g, c, Vector3(-46, 0, 0), Vector3(18, 117, 12), s * 34)
		_box(g, c, Vector3(47 + s * 18, 0, 0), Vector3(18, 110, 12), -s * 20)


func _pillow(p: Node3D, c: String, edge: String) -> void:
	_egg(p, c, Vector3.UP * 77, Vector3(339, 77, 288), 0, 16)
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			_egg(p, c, Vector3(189 * s, 75, 155 * t), Vector3(133, 67, 111), s * 9)
			_egg(p, edge, Vector3(301 * s, 69, 227 * t), Vector3.ONE * 24)
	_tube(p, edge, Vector3.UP * 160, 34, 10)


func _present(p: Node3D, c: String, ribbon: String) -> void:
	_box(p, c, Vector3.UP * 216, Vector3(563, 432, 486))
	_box(p, c, Vector3.UP * 441, Vector3(594, 89, 515))
	_box(p, ribbon, Vector3.UP * 246, Vector3(80, 492, 522))
	_box(p, ribbon, Vector3.UP * 246, Vector3(602, 490, 80))
	for s: int in [-1, 1]:
		for i in 4:
			_box(p, MILK, Vector3(s * (85 + i * 55), 438, 260), Vector3(25, 10, 7))
	for i in 5:
		for j in 3:
			if i == 2:
				continue
			_box(p, MILK if look % 2 else ribbon, Vector3((i - 2) * 107, 77 + j * 114, 244), Vector3(27, 27, 5), 45 if look < 2 else 12)
	_bow(p, Vector3.UP * 555, 220, ribbon, MILK)


func _candle(p: Node3D, c: String, h: float, r: float) -> void:
	_tube(p, c, Vector3.UP * h / 2, r, h)
	_tube(p, MILK, Vector3.UP * h, r * 1.04, 16)
	_tube(p, b, Vector3.UP * h * 0.24, r * 1.02, 21)
	_line(p, INK, Vector3.UP * h, Vector3.UP * (h + 39), 5)
	_egg(p, "light", Vector3.UP * (h + 57), Vector3(24, 45, 23), -11)


func _floor(id: String) -> void:
	var p := base
	match id:
		"rug_round": _matwork(false)
		"rug_long":
			_box(p, a, Vector3.UP * 9, Vector3(1940, 18, 894))
			for s: int in [-1, 1]:
				for i in 15:
					_box(p, MILK, Vector3(1021 * s, 9, 58 * (i - 7)), Vector3(145, 13, 24))
				for i in 3:
					_box(p, [b, dark, pale][i], Vector3(s * (906 - 72 * i), 19, 0), Vector3(53, 4, 888))
			for i in 5:
				var g := _group(p, Vector3((i - 2) * 290, 20, 0), 0, 0, 45)
				_box(g, b, Vector3.ZERO, Vector3(195, 3, 195))
				_box(g, dark, Vector3.UP * 2, Vector3(119, 3, 119))
				_box(g, MILK, Vector3.UP * 4, Vector3(59, 3, 59))
		"marigold_pot", "cactus":
			_tube(p, a, Vector3.UP * 133, 133, 266, 188)
			_tube(p, b, Vector3.UP * 254, 198, 65)
			_tube(p, WOOD, Vector3.UP * 287, 174, 8)
			_seam(p, 198, 254, 21, 12)
			_flower(p, Vector3(0, 135, 168), 67, pale, dark, 102)
			if id == "cactus":
				_cactus()
			else:
				_bunch(p, 290, true)
		"balloons":
			for i in 5:
				var at := Vector3([-243, 222, 4, -101, 108][i], [990, 1070, 1250, 848, 902][i], [-70, -90, -50, 112, 145][i])
				var c: String = [a, b, pale, dark, a][i]
				_line(p, MILK, Vector3.UP * 97, at, 5)
				_egg(p, c, at, Vector3(172, 217, 166), i * 7 - 13, 28)
				_tube(p, c, at - Vector3.UP * 211, 28, 38, 8)
				_egg(p, MILK, at + Vector3(-65, 101, 122), Vector3(21, 42, 11), -26)
			_tube(p, dark, Vector3.UP * 49, 104, 98, 58)
			_bow(p, Vector3(0, 125, 32), 101, b, a)
		"candle_stand", "side_table", "stool":
			var tall := id == "candle_stand"
			var h := 705 if tall else (640 if id == "side_table" else 440)
			var r := 186 if tall else (405 if h == 640 else 270)
			if h == 440:
				for i in 4:
					_line(p, WOOD, _around(i, 4, 220, 5), _around(i, 4, 147, 360), 37)
			else:
				_tube(p, dark, Vector3.UP * 43, r * 0.85, 86, r * 0.51)
				_tube(p, a, Vector3.UP * h * 0.5, 67, h - 80, 44)
				_egg(p, b, Vector3.UP * h * 0.48, Vector3(106, 123, 106), 0, 12)
				_tube(p, pale, Vector3.UP * 146, 93, 35)
			_tube(p, dark, Vector3.UP * (h - 77), r * 0.79, 54, r)
			_tube(p, a, Vector3.UP * (h - 30), r, 52, -1, 24)
			_seam(p, r * 0.91, h - 4, 29, 9)
			_tube(p, b, Vector3.UP * (h - 3), r * 0.74, 9, -1, 24)
			if h == 640:
				for i in 12:
					var ray := _group(p, _around(i, 12, 187, h), 0, 0, i * 30)
					_egg(ray, dark if i % 2 else MILK, Vector3.ZERO, Vector3(32, 2, 73))
				_tube(p, a, Vector3.UP * (h + 1), 94, 6, -1, 20)
			elif h == 440:
				_tube(p, dark, Vector3.UP * (h + 1), 106, 7, -1, 24)
				_tube(p, pale, Vector3.UP * (h + 4), 91, 5, -1, 24)
				for i in 4:
					_tube(p, dark, _around(i, 4, 45, h + 6), 16, 4, -1, 8)
			if tall:
				_candle(_group(p, Vector3.UP * h), pale, 284, 96)
				_bow(p, Vector3(0, 738, 111), 124, a, MILK)
		"gift_big": _present(p, a, b)
		"gift_pile":
			for i in 3:
				var g := _group(p, [Vector3(-117, 0, -62), Vector3(-161, 357, -52), Vector3(204, 0, 108)][i], 0, 0, i * 17 - 13)
				g.scale = Vector3.ONE * [0.73, 0.54, 0.58][i]
				_present(g, [dark, b, a][i], [b, a, pale][i])
		"lantern_stand":
			_tube(p, dark, Vector3.UP * 60, 194, 120, 92)
			_line(p, WOOD, Vector3.ZERO, Vector3(-68, 1320, 0), 29)
			_line(p, WOOD, Vector3(-365, 1330, 0), Vector3(372, 1440, 0), 23)
			for i in 3:
				var g := _group(p, Vector3(274 * (i - 1), [964, 792, 1125][i], 44), i * 6 - 5)
				_line(g, HONEY, Vector3.ZERO, Vector3(0, [390, 596, 300][i], -44), 6)
				_egg(g, [a, b, pale][i], Vector3.ZERO, Vector3(148, 191, 140), 0, 12)
				for j in range(-2, 3):
					_tube(g, dark, Vector3.UP * j * 73, 151 - 12 * j * j, 13)
				_tube(g, HONEY, Vector3.DOWN * 211, 26, 103, 12)
		"guitar": _guitar()
		"plush_dino": _plush()
		"petal_path":
			for i in 35:
				var at := Vector3(i * 39 - 663, 8, 136 * sin(i * 0.26) + 92 * sin(i * 4.4))
				_egg(_group(p, at, 0, 0, i * 137), [a, b, pale, dark][i % 4], Vector3.ZERO, Vector3(43, 8, 26), 0, 8)
		"flower_arch": _arch()
		"cushion_pile":
			for i in 3:
				var cushion := _group(p, Vector3(29 * i - 29, 146 * i, 0), 0, 0, [12, -16, 5][i])
				_pillow(cushion, [dark, b, a][i], pale)
				if i == 2:
					for j in 8:
						var patch := _group(cushion, _around(j, 8, 126, 144), 0, 0, j * 45)
						_egg(patch, b, Vector3.ZERO, Vector3(29, 10, 57), 0, 6)
					_seam(cushion, 85, 153, 17, 9)


func _matwork(lace: bool) -> void:
	var p := base
	if lace:
		p = _group(base, Vector3.ZERO)
		p.scale = Vector3(0.318, 0.48, 0.318)
		_tube(p, MILK, Vector3.UP * 6, 569, 12, -1, 36)
		for i in 16:
			var loop := Felt.hoop(84, 139)
			loop.rings = 10
			loop.ring_segments = 4
			Felt.add(p, loop, _mat(MILK), _around(i, 16, 652, 10), Vector3(1, 0.32, 1))
		_seam(p, 512, 13, 38, 13, dark)
		_tube(p, pale, Vector3.UP * 13, 463, 4, -1, 36)
		_flower(p, Vector3.UP * 18, 369, MILK, b, 0)
		p.get_child(-1).scale.y = 0.15
		return
	_spin(p, dark, [0, 10, 754, 10, 754, 0], 18, 43, 90)
	_tube(p, a, Vector3.UP * 11, 680, 6, -1, 48)
	_seam(p, 635, 15, 40, 15)
	for i in 12:
		var g := _group(p, _around(i, 12, 437, 16), 0, 0, 30 * i)
		_egg(g, MILK if i % 2 else b, Vector3.ZERO, Vector3(86, 6, 158))
		_egg(g, dark, Vector3.ZERO, Vector3(33, 8, 66), 0, 6)
	_flower(p, Vector3.UP * 17, 293, b, dark, 0)
	p.get_child(-1).scale.y = 0.15


func _face(p: Node3D, at: Vector3, w: float) -> void:
	for s: int in [-1, 1]:
		_egg(p, INK, at + Vector3(s * w, 0, 0), Vector3(23, 31, 19) * w / 83)
		_egg(p, MILK, at + Vector3(s * w - w * 0.07, w * 0.13, w * 0.2), Vector3.ONE * w * 0.082, 0, 6)
		_egg(p, "ff8c88", at + Vector3(s * w * 1.28, -w * 0.38, -w * 0.08), Vector3(24, 13, 11) * w / 83)


func _cactus() -> void:
	var g := _group(base, Vector3.UP * 285, -5)
	_egg(g, LEAF, Vector3.UP * 203, Vector3(136, 276, 127), 0, 12)
	for s: int in [-1, 1]:
		_line(g, LEAF, Vector3.UP * 117, Vector3(s * 187, 149, 0), 52)
		_egg(g, LEAF, Vector3(s * 194, 203 + s * 31, 0), Vector3(68, 123 + s * 31, 69), -s * 12)
		for j in 3:
			_box(g, PEA, Vector3(s * 40, 63 + j * 40, 111), Vector3(9, 21, 11), s * 19)
	_face(g, Vector3(0, 272, 110), 61)
	var hat := _group(g, Vector3(7, 417, 0), -14)
	_tube(hat, a, Vector3.UP * 105, 125, 210, 6)
	_tube(hat, b, Vector3.UP * 12, 131, 33, 115)
	_egg(hat, b, Vector3.UP * 218, Vector3.ONE * 41)
	_bow(g, Vector3(0, 115, 131), 74, b, dark)


func _bunch(p: Node3D, y: int, orange := false) -> void:
	for i in 8:
		var at := _around(i, 7, 184, y + 149 + 39 * (i % 3)) if i < 7 else Vector3.UP * (y + 294)
		_line(p, LEAF, Vector3.UP * 40, at, 11)
		var leaf := _group(p, at - Vector3.UP * 87, 0, 0, 360.0 * i / 7)
		_egg(leaf, LEAF if i % 2 else PEA, Vector3.BACK * 33, Vector3(64, 35, 125), 0, 6)
		var c: String = [HONEY, "ff7521", b, a][i % 4] if orange else [a, b, PINK, HONEY, pale][i % 5]
		if not orange and i in [0, 2, 5, 7]:
			var rose := _group(p, at, 0, 47, i * 43)
			_spin(rose, c, [0, 34, 59, 47, 88, 8, 55, -58, 0, -61], 5, 14, 15)
			_spin(rose, dark, [0, 64, 31, 67, 46, 33], 4, 10, 12)
		else:
			_flower(p, at, 101, c, dark if i % 2 else MILK, 47)


func _arch() -> void:
	for s: int in [-1, 1]:
		var at := Vector3(855 * s, 0, 0)
		_tube(base, dark, at + Vector3.UP * 101, 188, 202, 127)
		_tube(base, b, at + Vector3.UP * 193, 154, 46)
		_line(base, LEAF, at, at + Vector3.UP * 1245, 61)
		for j in 4:
			_egg(base, PEA, at + Vector3(-49 * s, 352 + j * 230, 39), Vector3(68, 126, 58), s * 35)
			_flower(base, at + Vector3(0, 332 + 230 * j, 74), 119, a if j % 2 else b, MILK, 78)
	var prev := Vector3(-855, 1245, 0)
	for i in 11:
		var at := Vector3(-855 * cos(i * PI / 10), 1245 + 508 * sin(i * PI / 10), 0)
		if i:
			_line(base, LEAF, prev, at, 74)
		_flower(base, at + Vector3.BACK * 59, 150 if i % 2 else 124, [b, a, pale][i % 3], dark, 67)
		prev = at


func _guitar() -> void:
	for s: int in [-1, 1]:
		_line(base, WOOD, Vector3(0, 472, -118), Vector3(s * 176, 12, 129), 22)
	_line(base, WOOD, Vector3(0, 472, -118), Vector3(0, 10, -210), 21)
	var g := _group(base, Vector3(-42, 40, 55), -8, -12)
	_egg(g, a, Vector3.UP * 195, Vector3(208, 196, 87), 0, 16)
	_egg(g, a, Vector3.UP * 388, Vector3(151, 146, 76), 0, 14)
	_box(g, WOOD, Vector3.UP * 643, Vector3(77, 494, 63))
	_box(g, b, Vector3.UP * 882, Vector3(124, 155, 74))
	for i in 3:
		_box(g, MILK, Vector3.UP * (839 + i * 43), Vector3(173, 18, 23))
	var hole := _group(g, Vector3(0, 327, 73), 0, 90)
	_tube(hole, b, Vector3.ZERO, 86, 18, -1, 20)
	_tube(hole, INK, Vector3.UP * 12, 62, 12, -1, 20)
	_box(g, dark, Vector3(0, 137, 86), Vector3(148, 37, 26))
	for i in 4:
		_line(g, MILK, Vector3((i - 1.5) * 16, 137, 104), Vector3((i - 1.5) * 13, 902, 44), 3)
	for s: int in [-1, 1]:
		_flower(g, Vector3(s * 121, 214, 69), 48, b, dark, 84)


func _plush() -> void:
	var p := base
	_egg(p, a, Vector3(0, 306, -41), Vector3(286, 305, 251), 0, 14)
	_egg(p, pale, Vector3(0, 250, 137), Vector3(186, 199, 112), 0, 12)
	for s: int in [-1, 1]:
		_egg(p, a, Vector3(239 * s, 152, 167), Vector3(151, 151, 207), s * 13, 12)
		_egg(p, b, Vector3(239 * s, 141, 342), Vector3(95, 95, 38))
		_egg(p, a, Vector3(268 * s, 339, 22), Vector3(105, 193, 103), s * 38, 10)
	_bow(p, Vector3(0, 365, 239), 127, b, dark)
	var g := _group(p, Vector3(0, 594, 4), -10, -16)
	var frill := _group(g, Vector3.FORWARD * 65, 0, 90)
	_spin(frill, dark, [0, 35, 325, 22, 338, 0, 312, -40, 0, -40], 10, 41, 40)
	_seam(frill, 294, 29, 27, 13)
	_egg(g, a, Vector3.ZERO, Vector3(269, 234, 206), 0, 16)
	_face(g, Vector3(0, 12, 179), 133)
	_egg(g, pale, Vector3(0, -81, 211), Vector3(154, 94, 101), 0, 12)
	for s: int in [-1, 1]:
		var horn := _group(g, Vector3(113 * s, 117, 121), -s * 19, 27)
		_tube(horn, MILK, Vector3.UP * 93, 57, 186, 6)
		_egg(g, dark, Vector3(49 * s, -65, 303), Vector3(13, 18, 9))
	_tube(g, MILK, Vector3(0, 43, 256), 32, 101, 4)


func _table(id: String) -> void:
	var p := base
	match id:
		"vase", "bouquet":
			var vase := id == "vase"
			var g := _group(p, Vector3.ZERO, 0, 0, -9)
			if not vase:
				g.rotation_degrees = Vector3(-38, 39, 0)
				g.position = Vector3(90, 51, 107)
			g.scale = Vector3.ONE * 0.77
			if vase:
				_spin(g, dark, [0, 301, 140, 301, 109, 239, 183, 142, 119, 0, 0, 0])
				_tube(g, b, Vector3.UP * 278, 139, 31)
				_seam(g, 176, 146, 17, 11)
			else:
				_spin(g, pale, [259, 286, 63, 79, 88, 0], 8, 18, 24)
			_bunch(g, 294 if vase else 251)
			_bow(g, Vector3(0, 197 if vase else 133, 165 if vase else 148), 108, a, b)
		"cake_tower":
			_tube(p, dark, Vector3.UP * 18, 209, 36, 242, 24)
			for i in 3:
				var r := 207 - i * 49
				var y := 36 + i * 144
				_tube(p, [a, pale, a][i], Vector3.UP * (y + 72), r, 144, -1, 24)
				_tube(p, b, Vector3.UP * (y + 16), r + 4, 23, -1, 24)
				var icing := _group(p, Vector3.UP * (y + 144))
				_spin(icing, MILK, [0, 3, r + 5, 2, r + 7, -31], 12, 6, 30)
				_seam(p, r + 1, y + 67, 16, 10)
			_xv(p, Vector3.UP * 535, 1.18, dark)
			for i in 4:
				_flower(p, Vector3((i % 2 * 2 - 1) * (163 - i * 24), 168 + i * 91, 97), 49, b, dark)
		"cupcakes", "pan_dulce": _sweets(id == "cupcakes")
		"candles":
			for i in 3:
				_candle(_group(p, [Vector3(-88, 0, -66), Vector3(84, 0, -48), Vector3(5, 0, 83)][i]), [a, pale, dark][i], 273 - i * 59, 81)
		"photo_frame":
			_line(p, WOOD, Vector3(0, 228, -57), Vector3(0, 6, -151), 20)
			_photo(_group(p, Vector3(0, 177, 26), 0, -16), a)
		"tiara_cushion":
			var g := _group(p, Vector3.ZERO)
			g.scale = Vector3.ONE * 0.7
			_pillow(g, a, b)
			_crown(_group(p, Vector3.UP * 104), true)
		"heels_box": _heels()
		"teacups", "punch_cups": _cups(id == "teacups")
		"doily": _matwork(true)
		"jar_lights", "candy_jar": _jar(id == "jar_lights")
		"music_box", "last_doll":
			var music := id == "music_box"
			if music:
				_tube(p, dark, Vector3.UP * 67, 168, 134, 179, 20)
				_tube(p, b, Vector3.UP * 126, 186, 34, -1, 20)
				_seam(p, 175, 70, 19, 10)
				_bow(p, Vector3(0, 79, 178), 68, a, MILK)
			var g := _group(p, Vector3.UP * (145 if music else 0), -8 if music else 0, 0, -21 if music else 9)
			g.scale = Vector3.ONE * (0.73 if music else 1.0)
			_doll(g, music)


func _crown(p: Node3D, openwork := false) -> void:
	_spin(p, HONEY, [136, 43, 149, 47, 143, 0, 132, 0, 136, 43], 0, 0, 24)
	for i in 9:
		var g := _group(p, _around(i, 9, 139), 0, 0, 40 * i)
		var h := 144 if i == 0 else 99
		if openwork:
			for s: int in [-1, 1]:
				_line(g, HONEY, Vector3(46 * s, 31, -6), Vector3(0, h + 36, 0), 11)
			_box(g, a, Vector3(0, 96, 12), Vector3(24, 24, 12), 45)
		else:
			_tube(g, HONEY, Vector3.UP * (39 + h * 0.46), 52, h, 5, 5)
		_egg(g, MILK, Vector3.UP * (38 + h), Vector3.ONE * 15)
		_box(g, dark, Vector3(0, 64, 32), Vector3(30, 30, 14), 45)


func _doll(p: Node3D, music: bool) -> void:
	_spin(p, a, [0, 219, 59, 206, 64, 133, 153, 33, 139, 12, 0, 12], 9, 13, 23)
	_spin(p, pale, [130, 73, 160, 36, 149, 21], 9, 13, 27)
	_spin(p, b, [68, 147, 112, 92, 102, 81], 9, 9, 23)
	for s: int in [-1, 1]:
		var dancing: bool = music and s == 1
		_egg(p, PEA, Vector3(s * 91, 232 if dancing else 178, 6), Vector3(36, 74, 38), -33 if dancing else s * 49)
		_egg(p, PEA, Vector3(s * 57, 26, 81), Vector3(45, 28, 54))
	_bow(p, Vector3(0, 141, 74), 54, dark, MILK)
	_seam(p, 151, 37, 10, 6, MILK)
	var g := _group(p, Vector3.UP * 298, 9, -11)
	_egg(g, PEA, Vector3.ZERO, Vector3(119, 108, 102), 0, 12)
	for i in 3:
		_egg(g, b, Vector3(0, 85 - i * 45, -58 - i * 29), Vector3(25, 59, 48))
	_face(g, Vector3(0, 12, 85), 58)
	_egg(g, "c2dc82", Vector3(0, -29, 96), Vector3(79, 51, 62), 0, 10)
	for s: int in [-1, 1]:
		_egg(g, LEAF, Vector3(s * 22, -22, 154), Vector3(6, 8, 5))
	var crown := _group(g, Vector3(0, 91, 14))
	crown.scale = Vector3.ONE * 0.39
	if music:
		_bow(g, Vector3(-58, 78, 59), 59, b, dark)
	else:
		_crown(crown)


func _sweets(cakes: bool) -> void:
	_spin(base, a, [0, 25, 172, 25, 238, 56, 251, 45, 161, 0, 0, 0], 10, 6, 30)
	_seam(base, 235, 55, 24, 10)
	if cakes:
		_tube(base, dark, Vector3.UP * 128, 27, 256)
		_tube(base, b, Vector3.UP * 224, 147, 24, 162)
	for i in (8 if cakes else 5):
		var at := _around(i, 5, 155, 35) if i < 5 else _around(i, 3, 82, 237)
		var g := _group(base, at, 0, 0, i * 68)
		var c: String = [pale, MILK, a, b, "a9513c"][i % 5]
		if cakes:
			_tube(g, dark, Vector3.UP * 38, 48, 76, 67)
			_spin(g, c, [0, 152, 42, 131, 38, 117, 72, 96, 58, 74, 0, 74], 6, 8, 12)
			_egg(g, PINK, Vector3.UP * 151, Vector3.ONE * 19, 0, 6)
		else:
			_egg(g, "d78038", Vector3.UP * 42, Vector3(95, 52, 98), 0, 8)
			_egg(g, c, Vector3.UP * 62, Vector3(91, 54, 94), 0, 12)
			for j in range(-2, 3):
				var line := _group(g, Vector3(j * 30, 114 - 3 * j * j, 0), -j * 14)
				for s: int in [-1, 1]:
					_line(line, "af572c", Vector3.ZERO, Vector3(9, -13, 58 * s), 5)


func _heels() -> void:
	_box(base, dark, Vector3.UP * 13, Vector3(513, 26, 371))
	_box(base, a, Vector3(0, 61, 177), Vector3(515, 97, 18))
	_box(base, a, Vector3(0, 61, -177), Vector3(515, 97, 18))
	_bow(base, Vector3(0, 76, 192), 72, b, MILK)
	for s: int in [-1, 1]:
		_box(base, a, Vector3(s * 248, 61, 0), Vector3(18, 97, 342))
		var g := _group(base, Vector3(0, 25, s * 83), 0, 0, -9)
		var shoe := PackedVector2Array([
			Vector2(-176, -238), Vector2(-134, -216), Vector2(-112, -159),
			Vector2(64, -48), Vector2(91, -84), Vector2(168, -62),
			Vector2(203, -32), Vector2(179, -4), Vector2(55, -4),
			Vector2(-74, -100), Vector2(-131, -109), Vector2(-147, -4),
			Vector2(-169, -4), Vector2(-172, -123), Vector2(-193, -169)])
		Felt.add(g, Cutout.extrude(shoe, 99), _mat(PINK), Vector3.FORWARD * 50, Vector3.ONE, Vector3(90, 0, 0))
		_egg(g, PINK, Vector3(130, 44, 0), Vector3(87, 44, 69), 0, 12)
		_line(g, pale, Vector3(-133, 172, 0), Vector3(66, 40, 0), 13)
		_bow(g, Vector3(117, 92, 42), 49, b, MILK)
		_box(g, b, Vector3(-151, 14, 0), Vector3(22, 21, 105))


func _cups(tea: bool) -> void:
	for i in (2 if tea else 10):
		var at := Vector3((i * 2 - 1) * 132, 0, i * 49 - 26)
		if not tea:
			# Six on the tray, three in the gaps and one on top.
			if i < 6:
				at = _around(i, 3, 171) if i < 3 else -_around(i, 3, 85)
			else:
				at = _around(i, 3, 85, 147) if i < 9 else Vector3.UP * 294
		var g := _group(base, at)
		if not tea:
			g.position.y *= 0.77
			g.scale.y = 0.77
		var c := a if i % 2 else pale
		if tea:
			_tube(g, b, Vector3.UP * 11, 97, 22, 134)
			var handle := Felt.hoop(31, 49)
			handle.rings = 12
			handle.ring_segments = 5
			Felt.add(g, handle, _mat(c), Vector3((i * 2 - 1) * 92, 96, 0), Vector3.ONE, Vector3(90, 0, 0))
		else:
			g.scale.x = 0.71
			g.scale.z = 0.71
		_tube(g, c, Vector3.UP * 80, 56, 135, 99)
		_tube(g, b, Vector3.UP * 148, 102, 16)
		_tube(g, WOOD if tea else "db2850", Vector3.UP * 157, 87, 4)
		if tea:
			_flower(g, Vector3(0, 88, 81), 38, dark, b, 71)
		else:
			_egg(g, HONEY, Vector3(42, 161, 31), Vector3(28, 8, 25), 0, 6)


func _jar(lights: bool) -> void:
	_tube(base, dark, Vector3.UP * 18, 125, 36, 148)
	_tube(base, "304b71" if lights else pale, Vector3.UP * 175, 127, 291, 122)
	for i in 21:
		var at := _around(i, 7, 130, 79 + 91 * floori(i / 7.0) + 24 * sin(i * 4))
		if lights:
			_egg(base, "light", at, Vector3.ONE * (16 + i % 3 * 6), 0, 8)
		else:
			_egg(base, [a, b, MILK, PINK][i % 4], at, Vector3(50, 53, 47), i * 36, 8)
	for s: int in [-1, 1]:
		_line(base, "a6ebde", Vector3(s * 136, 28, 66), Vector3(s * 130, 324, 66), 8)
	_line(base, MILK, Vector3(-114, 188, 109), Vector3(-111, 277, 109), 7)
	_tube(base, a, Vector3.UP * 328, 158, 47, 116)
	_tube(base, b, Vector3.UP * 361, 125, 41)
	_seam(base, 125, 363, 17, 8)
	_bow(base, Vector3(0, 329, 154), 77, pale, dark)
	_egg(base, a, Vector3.UP * 397, Vector3(49, 34, 49), 0, 10)


func _stego(p: Node3D, body: String, plates: String) -> void:
	_egg(p, body, Vector3(5, 0, 0), Vector3(84, 54, 11), 0, 12)
	_egg(p, body, Vector3(84, -11, 0), Vector3(65, 17, 9), -18)
	for i in 5:
		_box(p, plates, Vector3(i * 29 - 53, 55 - 5 * (i - 2) * (i - 2), -6), Vector3(29, 30, 7), 45)
	for s: int in [-1, 1]:
		_egg(p, body, Vector3(s * 43, -42, 1), Vector3(17, 32, 11))
	_egg(p, body, Vector3(-82, -11, 5), Vector3(42, 37, 13), 11)
	_egg(p, INK, Vector3(-97, -4, 18), Vector3(6, 8, 3), 0, 6)


func _photo(p: Node3D, c: String, small := false, index := 0) -> void:
	_box(p, dark if look == 3 and c == a else c, Vector3.ZERO, Vector3(329, 347, 33))
	_box(p, MILK, Vector3(0, 11, 19), Vector3(284, 275, 11))
	if index == 1:
		_flower(p, Vector3(0, 15, 61), 113, a, b, 90)
	elif index == 3:
		_xv(p, Vector3(0, 12, 37), 1.1, dark)
	else:
		_stego(_group(p, Vector3(-9, 12, 32), 9 - index * 12), LEAF if index == 0 else dark, PINK)
	if small:
		return
	_bow(p, Vector3(-87, 66, 58), 39, b, dark)
	_flower(p, Vector3(132, -114, 45), 63, b, dark, 90)


func _wall(id: String) -> void:
	var p := _group(base, Vector3.ZERO)
	p.scale.z = 0.48
	match id:
		"xv_medallion", "flower_hoop", "sun_mirror", "paper_fans":
			var g := _group(p, Vector3.ZERO, 0, 90)
			if id == "paper_fans":
				for i in 3:
					var fan := _group(g, [Vector3(-238, 32, -50), Vector3(215, 86, -109), Vector3(43, 138, 131)][i])
					fan.scale = Vector3.ONE * (1 - i * 0.16)
					_spin(fan, [a, b, pale][i], [0, 0, 311, 0, 305, -32], 18, 32, 72)
					_tube(fan, dark, Vector3.UP * 19, 84, 39)
					_seam(fan, 246, 0, 24, 14)
			elif id == "flower_hoop":
				var ring := Felt.hoop(286, 332)
				ring.rings = 28
				Felt.add(g, ring, _mat(b), Vector3.UP * 26)
				for i in 7:
					_flower(g, _around(i - 3, 15, 305, 88), 86, [a, pale, b][i % 3], dark, 0)
				_bow(p, Vector3(0, 291, 69), 116, a, b)
			else:
				var sun := id == "sun_mirror"
				_spin(g, a if sun and look != 3 else (b if sun else a), [0, 32, 263, 25, 315, 12], 16, 75 if sun else 23, 64)
				_tube(g, dark, Vector3.UP * 41, 227, 31, -1, 32)
				_tube(g, "96d9e3" if sun else b, Vector3.UP * 62, 198, 23, -1, 32)
				_seam(g, 213, 59, 33, 12)
				if sun:
					for i in 2:
						_box(p, MILK, Vector3(i * 63 - 83, 51, 79), Vector3(25, 161 + i * 59, 7), -34)
				else:
					_xv(p, Vector3(0, 0, 87), 1.65, dark)
		"dino_banner", "wall_quilt":
			var quilt := id == "wall_quilt"
			_box(p, dark, Vector3.ZERO, Vector3(1100 if quilt else 722, 850 if quilt else 720, 17))
			if quilt:
				for i in 12:
					var at := Vector3(259 * (i % 4 - 1.5), 264 * (1 - floori(i / 4.0)), 17)
					_box(p, [a, b, pale][i % 3], at, Vector3(252, 258, 16))
					if i % 3 == 1:
						_box(p, dark, at + Vector3.BACK * 16, Vector3(146, 146, 18), 45)
					else:
						_flower(p, at + Vector3.BACK * 41, 96, MILK, dark, 90)
			else:
				_box(p, a, Vector3.BACK * 16, Vector3(664, 663, 22))
				var patch := _group(p, Vector3(-23, 11, 54))
				patch.scale = Vector3(2.24, 2.24, 1)
				_stego(patch, dark if look == 3 else MILK, b)
				_box(p, WOOD, Vector3(0, 353, 25), Vector3(798, 35, 43))
				for i in 13:
					_box(p, MILK, Vector3(47 * (i - 6), -295, 39), Vector3(24, 11, 12))
		_: _swag(p, id)


func _swag(p: Node3D, id: String) -> void:
	var photos := id == "photo_string"
	var width := 1400 if photos else 1800
	var n := 4 if photos else (7 if id == "papel_picado" else (11 if id == "marigold_garland" else 15))
	var offset := 89 if id == "marigold_garland" else (112 if id == "ribbon_swag" else 178)
	var prev := Vector3(-width * 0.5, offset, 25)
	for i in n:
		var t := (i + 1.0) / n
		var to := Vector3(width * (t - 0.5), offset - 710 * t * (1 - t), 25)
		var c: String = [a, b, pale, dark][i % 4]
		if id == "papel_picado":
			c = [a, b, dark][i % 3]
		_line(p, dark if id == "fairy_lights" else MILK, prev, to, 12)
		var g := _group(p, (prev + to) * 0.5, rad_to_deg(atan2(to.y - prev.y, to.x - prev.x)))
		match id:
			"papel_picado":
				if not _papers.has(c):
					var paper := ShaderMaterial.new()
					paper.shader = preload("res://shaders/papel_picado.gdshader")
					paper.set_shader_parameter("color", Color(c))
					paper.set_shader_parameter("hearts", (i + look) % 2 == 0)
					_papers[c] = paper
				var flag := PlaneMesh.new()
				flag.orientation = PlaneMesh.FACE_Z
				flag.size = Vector2(212, 188)
				flag.subdivide_width = 4
				Felt.add(g, flag, _papers[c], Vector3(0, -95, 82))
			"photo_string":
				var card := _group(g, Vector3(0, -109, 44), sin(i) * 9)
				card.scale = Vector3.ONE * 0.66
				_photo(card, c, true, i)
				_box(g, WOOD, Vector3(0, -9, 88), Vector3(28, 75, 19), 6)
			"fairy_lights":
				_tube(g, c, Vector3.DOWN * 24, 39, 67, 24)
				_egg(g, "light", Vector3.DOWN * 93, Vector3(44, 57, 44))
			"marigold_garland":
				_flower(g, Vector3.BACK * 44, 89, [HONEY, "ff7423", a, b][i % 4], dark, 90)
			"ribbon_swag":
				_box(g, pale, Vector3.DOWN * 27, Vector3(134, 101, 30))
				_box(g, dark, Vector3(0, -51, 22), Vector3(131, 16, 8))
				if i % 7 == 0:
					_bow(g, Vector3(0, -18, 79), 144, a, b)
		prev = to
