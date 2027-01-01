class_name HallThings
extends RefCounted

const LIST := {
	"stage": {"name": "Party stage", "size": Vector3(2.6, .24, 1.3),
		"tops": [{"rect": Rect2(-1.24, -0.59, 2.48, 1.18), "y": 0.24}]},
	"long_table": {"name": "Banquet table", "size": Vector3(2.2, .52, .8),
		"tops": [{"rect": Rect2(-1.04, -0.35, 2.08, 0.7), "y": 0.52}]},
	"round_table": {"name": "Crochet table", "size": Vector3(.95, .46, .95),
		"tops": [{"rect": Rect2(-0.31, -0.31, 0.62, 0.62), "y": 0.46}]},
	"cabinet": {"name": "Flower sideboard", "size": Vector3(1.35, .82, .45),
		"tops": [{"rect": Rect2(-0.63, -0.2, 1.26, 0.4), "y": 0.82}]},
	"jukebox": {"name": "Jukebox", "size": Vector3(.72, 1.3, .5),
		"tops": []},
	"chair": {"name": "Woven chair", "size": Vector3(.46, .85, .46),
		"tops": [{"rect": Rect2(-0.18, -0.17, 0.36, 0.34), "y": 0.4}]},
	"armchair": {"name": "Patched armchair", "size": Vector3(.95, .95, .85),
		"tops": [{"rect": Rect2(-0.27, -0.16, 0.54, 0.48), "y": 0.42}]},
	"lamp": {"name": "Fringed lamp", "size": Vector3(.5, 1.45, .5),
		"tops": []},
	"trunk": {"name": "Travel trunk", "size": Vector3(.85, .5, .52),
		"tops": []},
	"mirror": {"name": "Dressing mirror", "size": Vector3(.62, 1.45, .35),
		"tops": []},
	"pinata": {"name": "Star piñata", "size": Vector3(.9, 1.75, .36),
		"tops": []},
	"window": {"name": "Arched window", "size": Vector3(1.5, 1.35, .2),
		"tops": []},
	"door": {"name": "Fiesta doors", "size": Vector3(1.5, 1.7, .15),
		"tops": []},
	"carpet": {"name": "The good rug", "size": Vector3(3.1, .045, 2.1),
		"tops": []},
	"broom": {"name": "Straw broom", "size": Vector3(.6, .9, .24),
		"tops": []},
	"duster": {"name": "Feather duster", "size": Vector3(.36, .9, .24),
		"tops": []},
	"cloth": {"name": "Polishing cloth", "size": Vector3(.4, .1, .32),
		"tops": []},
}

const MILK := "fff2cd"
const GOLD := "ffb526"
const ROSE := "da2859"
const WINE := "89234b"
const JADE := "168780"
const MINT := "78d3ba"
const WOOD := "91452e"
const HONEY := "d58040"
const DARK := "47243a"
const FACE := Vector3(90, 0, 0)

var part := Node3D.new()


static func make(id: StringName) -> Node3D:
	if Plush.has(id):
		return Plush.make(id)
	var kit := HallThings.new()
	var root := kit.part
	root.name = id
	if LIST.has(id):
		kit.call("_" + String(id))
	Felt.merge(root)
	for child: Node3D in root.get_children():
		child.show()
	return root


# Merge each moving piece before attaching it to the finished body.
func _joint(label: String, pivot: Vector3, build: Callable) -> void:
	var body := part
	part = Node3D.new()
	part.name = label
	part.position = pivot
	build.call()
	Felt.merge(part)
	part.hide()
	body.add_child(part)
	part = body


func _put(c: String, mesh: Mesh, p: Vector3, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	return Felt.add(part, mesh, Felt.material(Color(c), false), p, scale, rot)


func _box(c: String, p: Vector3, size: Vector3, angle := 0.0) -> void:
	_put(c, Felt.box(size), p, Vector3.ONE, Vector3(0, 0, angle))


func _oval(c: String, p: Vector3, size: Vector3, angle := 0.0, n := 8) -> void:
	var ball := Felt.ball(.5)
	ball.radial_segments = n
	ball.rings = n / 2 - 1
	_put(c, ball, p, size, Vector3(0, 0, angle))


func _tube(c: String, p: Vector3, r: float, top: float, h: float, rot := Vector3.ZERO, n := 12) -> MeshInstance3D:
	var mesh := Felt.tube(r, top, h)
	mesh.radial_segments = n
	mesh.rings = 0
	return _put(c, mesh, p, Vector3.ONE, rot)


func _sew(p: Vector3, length: float, count: int, c := MILK) -> void:
	for i in count:
		_box(c, p+Vector3(length*((i+.5)/count-.5), 0, 0), Vector3(length*.56/count, .009, .01), 3*sin(i))


# Short dashes merge into the wool surface with the rest of the piece.
func _running(at: Vector3, radius: float, count: int, size: Vector3, c := MILK) -> void:
	for i in count:
		var a := TAU*i/count
		_put(c, Felt.box(size), at+Vector3(sin(a), 0, cos(a))*radius, Vector3.ONE, Vector3(0, rad_to_deg(a), 0))


func _flower(p: Vector3, r: float, c: String) -> void:
	for i in 6:
		var a := PI*i/3
		_oval(c, p+Vector3(-sin(a), cos(a), 0)*r*.58, Vector3(.48, .88, .18)*r, i*60, 6)
	_tube(GOLD, p+Vector3(0, 0, .12*r), .29*r, .29*r, .18*r, FACE)


func _star(p: Vector3, r: float, rot := FACE) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.UP.rotated(i*PI/5)*r*(1 if i%2==0 else .48))
	_put(GOLD, Cutout.extrude(points, .014), p, Vector3.ONE, rot)


func _stage() -> void:
	_soft(WINE, Vector3(0, .1, 0), Vector3(2.54, .2, 1.24))
	for i in 7:
		_soft(HONEY if i%2 else "c27039", Vector3(0, .21, (i-3)*.185), Vector3(2.6, .06, .182))
		_oval(ROSE, Vector3((i-3)*.36, .14, .62), Vector3(.4, .186, .065), 0, 12)
	_sew(Vector3(0, .18, .654), 2.5, 38)
	_star(Vector3(0, .112, .655), .112)
	_star(Vector3(0, .239, 0), .42, Vector3.ZERO)
	_running(Vector3(0, .244, 0), .472, 34, Vector3(.052, .015, .021))
	for s in [-1, 1]:
		_sew(Vector3(0, .242, s*.59), 2.48, 32)
		_stud(Vector3(s*.72, .122, .652), .064)
		_star(Vector3(s*.942, .24, 0), .14, Vector3.ZERO)


func _legs(x: float, z: float, h: float, c := WOOD) -> void:
	for a in [-x, x]:
		for b in [-z, z]:
			_tube(c, Vector3(a, h*.5, b), .036, .051, h)


func _long_table() -> void:
	_legs(.92, .28, .48)
	_soft(MILK, Vector3(0, .393, 0), Vector3(2.2, .254, .8))
	_soft(ROSE, Vector3(0, .296, 0), Vector3(2.21, .043, .81))
	for x in [-1, 1]:
		_running(Vector3(x*.87, .522, 0), .139, 14, Vector3(.039, .009, .014), JADE)
		_star(Vector3(x*.87, .518, 0), .11, Vector3.ZERO)
	for i in 9:
		_flower(Vector3((i-4)*.239, .404, .402), .076, JADE if i%2 else ROSE)
	_sew(Vector3(0, .297, .406), 2.15, 44)
	for s in [-1, 1]:
		_box(JADE, Vector3(0, .521, s*.315), Vector3(2.19, .005, .042))
		_sew(Vector3(0, .525, s*.315), 2.16, 36)


func _round_table() -> void:
	_put(WOOD, Felt.lathe([Vector2(.29, .41), Vector2(.055, .32), Vector2(.08, .12), Vector2(.28, .05), Vector2(.29, 0)], 0, 0, 16), Vector3.ZERO)
	_tube(MINT, Vector3(0, .39, 0), .46, .44, .126, Vector3.ZERO, 32)
	for i in 20:
		var a := TAU*i/20
		var d := Vector3(sin(a), 0, cos(a))
		_tube(MILK, d*.449+Vector3(0, .333, 0), .074, .074, .025, Vector3(0, i*18, 0)+FACE, 8)
		_tube(JADE, d*.465+Vector3(0, .322, 0), .021, .021, .01, Vector3(90, i*18, 0), 6)
	_put(MILK, Felt.lathe([Vector2(0, .46), Vector2(.45, .46), Vector2(.47, .36)], 12, .009, 48), Vector3.ZERO)
	_running(Vector3(0, .462, 0), .409, 32, Vector3(.044, .012, .016), JADE)
	for i in 16:
		var a := TAU*i/16
		_tube(MINT, Vector3(.296*sin(a), .461, .296*cos(a)), .034, .034, .006, Vector3(0, i*22.5, 0), 6).scale.z = 1.83
	for r: float in [.22, .37]:
		var lace := Felt.hoop(r-.009, r+.009)
		lace.rings = 24
		lace.ring_segments = 4
		_put(JADE, lace, Vector3(0, .46, 0))


func _cabinet() -> void:
	_legs(.55, .14, .18)
	_soft(JADE, Vector3(0, .445, 0), Vector3(1.28, .65, .39))
	_soft(WOOD, Vector3(0, .78, 0), Vector3(1.35, .08, .45))
	_sew(Vector3(0, .781, .225), 1.24, 19)
	for s in [-1, 1]:
		_soft(MINT, Vector3(s*.31, .44, .2), Vector3(.584, .57, .038))
		_soft(JADE, Vector3(s*.31, .44, .22), Vector3(.49, .48, .015))
		_flower(Vector3(s*.33, .45, .23), .168, ROSE)
		_stud(Vector3(s*.093, .445, .237), .046)
		_sew(Vector3(s*.31, .225, .23), .44, 9)


func _arch(c: String, p: Vector3, r: float, h: float, depth: float) -> MeshInstance3D:
	var shape := PackedVector2Array([Vector2(-r, 0)])
	for i in 25:
		shape.append(Vector2(-r*cos(i*PI/24), -h-r*sin(i*PI/24)))
	shape.append(Vector2(r, 0))
	return _put(c, Cutout.extrude(shape, depth), p, Vector3.ONE, FACE)


func _jukebox() -> void:
	_arch(WINE, Vector3(0, 0, -.24), .36, .94, .43)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(GOLD)
	glow.emission_enabled = true
	glow.emission = Color("ff9421")
	_arch(GOLD, Vector3(0, .055, .19), .327, .885, .037).material_override = glow
	_arch(JADE, Vector3(0, .07, .227), .255, .87, .015)
	_tube(DARK, Vector3(0, .937, .25), .211, .211, .02, FACE, 28)
	_tube(ROSE, Vector3(0, .937, .265), .084, .084, .016, FACE)
	_tube(MILK, Vector3(0, .937, .28), .026, .026, .015, FACE)
	_arch(DARK, Vector3(0, .103, .243), .195, .316, .01)
	for i in 5:
		_box(HONEY, Vector3((i-2)*.078, .326, .256), Vector3(.026, .42-abs(i-2)*.058, .018))
	for s in [-1, 1]:
		_box(GOLD, Vector3(s*.294, .422, .236), Vector3(.089, .042, .023))
		_box(GOLD, Vector3(s*.294, .802, .236), Vector3(.089, .042, .023))
	_sew(Vector3(0, .042, .196), .626, 14)
	_soft(ROSE, Vector3(0, .692, .25), Vector3(.57, .132, .065))
	for i in 8:
		_box(MILK, Vector3((i-3.5)*.06, .696, .287), Vector3(.043, .068, .018))
	_star(Vector3(0, .34, .27), .103)
	for i in 10:
		_box(MILK, Vector3(.361, .09+i*.087, .124), Vector3(.014, .048, .019), 0)
	_stud(Vector3(0, .937, .292), .056)
	for i in 15:
		var a := (i-7)*.205
		_box(MILK, Vector3(.29*sin(a), .94+.29*cos(a), .23), Vector3(.019, .046, .017), -rad_to_deg(a)+14)


func _chair() -> void:
	_legs(.18, .18, .365, JADE)
	_soft(WOOD, Vector3(0, .349, 0), Vector3(.46, .072, .46))
	_sew(Vector3(0, .35, .231), .39, 8)
	for i in 11:
		_box(GOLD if i%2 else HONEY, Vector3((i-5)*.04, .39, 0), Vector3(.037, .015, .44))
		for j in 6:
			_box(MILK, Vector3((i-5)*.04, .398, (j-2.5)*.072), Vector3(.034, .008, .036))
	for s in [-1, 1]:
		_tube(JADE, Vector3(s*.18, .597, -.194), .04, .034, .49)
		_oval(GOLD, Vector3(s*.18, .819, -.194), Vector3(.079, .066, .079))
	_box(JADE, Vector3(0, .725, -.194), Vector3(.365, .153, .064))
	_box(JADE, Vector3(0, .537, -.194), Vector3(.34, .048, .05))
	_flower(Vector3(0, .728, -.16), .077, ROSE)


func _soft(c: String, p: Vector3, size: Vector3, angle := 0.0) -> void:
	# Flat caps keep the embroidery seated. Roll only the last few millimetres.
	var half := size*.5
	var r := minf(.042, minf(half.x, half.z)*.39)
	var lip := minf(r*.72, half.y*.58)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 4:
		var cap := row == 0 or row == 3
		var inset := lip if cap else 0.0
		var y := (half.y if cap else half.y-lip) * (1 if row < 2 else -1)
		for i in 8:
			var a := PI*.5*(i/2)
			var corner := Vector2.from_angle(a+PI*.25)*sqrt(2.0)
			var q := corner*Vector2(half.x-r, half.z-r)+Vector2.from_angle(a+PI*.5*(i%2))*(r-inset)
			tool.set_normal(Vector3.UP*signf(y) if cap else Vector3(cos(a+PI*.5*(i%2)), 0, sin(a+PI*.5*(i%2))))
			tool.add_vertex(Vector3(q.x, y, q.y))
			if row:
				var k := row*8+i
				var j := row*8+(i+1)%8
				for index: int in [k-8, k, j-8, j-8, k, j]:
					tool.add_index(index)
	for i in range(1, 7):
		for index: int in [0, i, i+1, 24, 25+i, 24+i]:
			tool.add_index(index)
	_put(c, tool.commit(), p, Vector3.ONE, Vector3(0, 0, angle))


# A coat button held on with a cross stitch.
func _stud(p: Vector3, r: float, c := GOLD) -> void:
	_oval(c, p, Vector3(2, 2, .86)*r, 0, 12)
	for side in [-1, 1]:
		_box(WINE, p+Vector3(0, 0, .43)*r, Vector3(.95, .2, .14)*r, 45*side)


func _pillow() -> ArrayMesh:
	var sphere := Felt.ball(1)
	sphere.radial_segments = 16
	sphere.rings = 7
	var data := sphere.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	for i in points.size():
		for axis in 3:
			var v := points[i][axis]
			points[i][axis] = signf(v)*pow(absf(v), .46)
			normals[i][axis] = signf(v)*pow(absf(v), 1.54)
		normals[i] = normals[i].normalized()
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


func _armchair() -> void:
	_legs(.33, .31, .155)
	var pillow := _pillow()
	_put(WINE, pillow, Vector3(0, .215, 0), Vector3(.455, .139, .405))
	_put(ROSE, pillow, Vector3(0, .569, -.265), Vector3(.444, .381, .168), Vector3(-9, 0, 0))
	_put("f56871", pillow, Vector3(0, .337, .091), Vector3(.336, .087, .335))
	for s in [-1, 1]:
		_put(ROSE, pillow, Vector3(s*.373, .401, .048), Vector3(.11, .204, .37))
		_stud(Vector3(s*.106, .625, -.084), .043)
	for side in [-1, 1]:
		for i in 8:
			_box(MILK, Vector3(side*.373, .606, .047+(i-3.5)*.063), Vector3(.024, .012, .035), 0)
	_sew(Vector3(0, .344, .425), .56, 14)
	_soft("ed9451", Vector3(-.217, .756, -.099), Vector3(.19, .177, .022), -9)
	_sew(Vector3(-.217, .817, -.085), .143, 5)
	_sew(Vector3(-.217, .694, -.085), .143, 5)
	_soft(JADE, Vector3(.154, .204, .409), Vector3(.175, .117, .014), -8)
	_sew(Vector3(.15, .202, .42), .135, 4)


func _lamp() -> void:
	_tube(WOOD, Vector3(0, .04, 0), .202, .174, .08)
	_tube(GOLD, Vector3(0, .57, 0), .029, .024, 1.05)
	for y: float in [.153, .924]:
		_oval(JADE, Vector3(0, y, 0), Vector3(.145, .187, .145), 0, 12)
	_tube(GOLD, Vector3(0, 1.225, 0), .25, .139, .343, Vector3.ZERO, 24)
	for i in 12:
		var a := TAU*i/12
		_tube(MILK, Vector3(.198*sin(a), 1.21, .198*cos(a)), .024, .024, .016, Vector3(73, i*30, 0), 6)
	for i in 28:
		var a := TAU*i/28
		_tube(ROSE if i%2 else WINE, Vector3(.237*sin(a), 1.018, .237*cos(a)), .022, .014, .108+.023*sin(i), Vector3.ZERO, 6)
	_tube(ROSE, Vector3(0, 1.082, 0), .251, .24, .042, Vector3.ZERO, 28)
	_running(Vector3(0, 1.082, 0), .249, 24, Vector3(.038, .012, .015))
	_oval(JADE, Vector3(0, 1.406, 0), Vector3(.091, .094, .091))


func _trunk() -> void:
	_box(WINE, Vector3(0, .023, 0), Vector3(.85, .046, .51))
	for s in [-1, 1]:
		_box(WOOD, Vector3(0, .18, s*.235), Vector3(.85, .36, .04))
		_box(WOOD, Vector3(.405*s, .18, 0), Vector3(.04, .36, .43))
	for s in [-1, 1]:
		for end in [-1, 1]:
			_box(DARK, Vector3(.28*s, .18, .24*end), Vector3(.086, .36, .046))
		_box(GOLD, Vector3(.28*s, .32, .268), Vector3(.107, .089, .022))
		_box(GOLD, Vector3(.28*s, .051, .268), Vector3(.068, .03, .017))
	_box(DARK, Vector3(0, .242, .29), Vector3(.22, .046, .048))
	for s in [-1, 1]:
		_oval(GOLD, Vector3(.107*s, .242, .27), Vector3(.061, .067, .067))
	_box(MINT, Vector3(-.119, .123, .26), Vector3(.155, .114, .012), -14)
	_flower(Vector3(-.12, .122, .271), .054, ROSE)
	_star(Vector3(.138, .115, .26), .085)
	_joint("lid", Vector3(0, .36, -.26), func() -> void:
		_box(HONEY, Vector3(0, .07, .26), Vector3(.85, .14, .52))
		_box(WINE, Vector3(0, -.003, .26), Vector3(.74, .014, .41))
		for s in [-1, 1]:
			_box(DARK, Vector3(.28*s, .07, .26), Vector3(.086, .15, .536))
			_box(GOLD, Vector3(.28*s, .032, .534), Vector3(.107, .061, .018))
		_box(JADE, Vector3(0, .145, .26), Vector3(.28, .01, .18))
		_star(Vector3(0, .152, .26), .089, Vector3.ZERO)
	)


func _mirror() -> void:
	for s in [-1, 1]:
		_oval(WOOD, Vector3(s*.265, .049, 0), Vector3(.105, .098, .35))
		_tube(WOOD, Vector3(s*.265, .43, 0), .043, .026, .79)
		_oval(GOLD, Vector3(s*.265, .828, 0), Vector3(.089, .091, .091))
	_box(WOOD, Vector3(0, .175, 0), Vector3(.548, .062, .062))
	_oval(WOOD, Vector3(0, .819, 0), Vector3(.525, 1.19, .128), 0, 20)
	_tube(GOLD, Vector3(0, .819, .045), .5, .5, .044, FACE, 36).scale = Vector3(.468, 1, 1.104)
	_tube("b6dce5", Vector3(0, .819, .068), .5, .5, .014, FACE, 36).scale = Vector3(.425, 1, 1.043)
	_oval(MILK, Vector3(-.066, 1.028, .079), Vector3(.047, .323, .01), -32)
	_oval(MILK, Vector3(.015, 1.027, .079), Vector3(.019, .154, .01), -32)
	for s in [-1, 1]:
		for i in 5:
			var a := .27+i*.185
			_oval(HONEY, Vector3(s*.261*sin(a), .819+.582*cos(a), .019), Vector3(.053, .109, .057), s*rad_to_deg(a)*.57)
		_oval(GOLD, Vector3(s*.262, .828, .048), Vector3(.046, .046, .035))
	_flower(Vector3(0, 1.356, .069), .096, ROSE)


func _pinata() -> void:
	_tube(MILK, Vector3(0, -.35, 0), .011, .011, .7, Vector3.ZERO, 6)
	var p := Vector3(0, -1.15, 0)
	_oval(ROSE, p, Vector3(.39, .39, .34), 0, 14)
	for i in 7:
		var a := TAU*i/7
		var d := Vector3(-sin(a), cos(a), 0)
		var c: String = [GOLD, JADE, "a05aca", GOLD, MINT, ROSE, JADE][i]
		_tube(c, p+d*.295, .101, .012, .31, Vector3(0, 0, rad_to_deg(a)), 10)
		_tube(MILK, p+d*.244, .081, .068, .034, Vector3(0, 0, rad_to_deg(a)), 10)
		for j in [-1, 1]:
			_box(c if j==1 else GOLD, p+d*.442+Vector3(j*.031, -.089, .008), Vector3(.03, .203, .016), j*19)
	_flower(p+Vector3(0, 0, .167), .139, GOLD)
	_stud(p+Vector3(0, 0, .201), .046, MILK)


func _window() -> void:
	_arch(WOOD, Vector3.ZERO, .73, .62, .09)
	_arch("84d5e6", Vector3(0, .05, .09), .663, .57, .015)
	_box(MILK, Vector3(0, .636, .12), Vector3(.057, 1.25, .036))
	_box(MILK, Vector3(0, .62, .12), Vector3(1.39, .06, .033))
	_soft(HONEY, Vector3(0, .061, .103), Vector3(1.5, .122, .211))
	for s in [-1, 1]:
		for j in 4:
			_oval(ROSE if j%2 else "f95669", Vector3(s*(.312+j*.094), .799, .149), Vector3(.156, .946-j*.1, .112), s*35)
		_tube(ROSE, Vector3(s*.61, .302, .147), .144, .065, .388).scale.z = .45
		for i in 3:
			_oval("f95669", Vector3(s*(.535+.074*i), .295, .195), Vector3(.076, .353, .036), (i-1)*s*10)
		_stud(Vector3(s*.61, .496, .22), .058, MILK)
		_oval(GOLD, Vector3(s*.609, .492, .15), Vector3(.221, .081, .134))


func _door() -> void:
	for side in [-1, 1]:
		var s: int = side
		_joint("left" if s<0 else "right", Vector3(.75*s, 0, 0), func() -> void:
			var x := -.375*s
			_box(JADE, Vector3(x, .85, .048), Vector3(.746, 1.7, .096))
			for y: float in [.412, 1.261]:
				_soft(MINT, Vector3(x, y, .101), Vector3(.608, .707, .014))
				_soft("20656a", Vector3(x, y, .11), Vector3(.55, .65, .014))
			_oval(GOLD, Vector3(1.71*x, .869, .13), Vector3(.105, .105, .071))
			_flower(Vector3(x, .431, .123), .164, ROSE)
			_soft(ROSE, Vector3(x, 1.244, .124), Vector3(.493, .371, .012))
			_box(ROSE, Vector3(x, 1.515, .124), Vector3(.493, .032, .012))
			for j in 5:
				_oval(ROSE, Vector3(x+(j-2)*.096, 1.057, .124), Vector3(.108, .115, .014))
				for k in [-1, 1]:
					var notch := PackedVector2Array([Vector2(-.049, 0), Vector2(-.033, 0), Vector2(0, .033*k), Vector2(.033, 0), Vector2(.049, 0), Vector2(.049, .036*k), Vector2(-.049, .036*k)])
					_put(ROSE, Cutout.extrude(notch, .012), Vector3(x+(j-2)*.098, 1.465, .118), Vector3.ONE, FACE)
			_flower(Vector3(x, 1.256, .134), .149, "20656a")
		)


func _handle(h: float) -> void:
	var d := Vector3(.21, 1, .144)
	var p := Vector3(0, h, 0)
	_tube(HONEY, p+d*(.87-h)*.5, .023, .021, .89-h, Vector3(8, 0, -12))
	_tube(JADE, p+d*(.81-h), .032, .034, .157, Vector3(8, 0, -12))
	for y: float in [.746, .863]:
		_tube(GOLD, p+d*(y-h), .036, .036, .018, Vector3(8, 0, -12), 8)
	_oval(GOLD, p+d*(.895-h), Vector3(.069, .067, .069))


# A rounded hank of yarn with a little extra stuffing at the tip.
func _hank(c: String, p: Vector3, size: Vector3, angle: float) -> void:
	var yarn := Felt.lathe([Vector2(0, .5), Vector2(.3, .38), Vector2(.5, -.26),
		Vector2(.39, -.45), Vector2(0, -.5)], 0, 0, 6)
	_put(c, yarn, p, size, Vector3(0, 0, angle))


func _broom() -> void:
	_handle(.224)
	_joint("head", Vector3(0, .245, 0), func() -> void:
		for i in 13:
			var x := (i-6)/6.0
			_hank(GOLD if i%3 else "e89028", Vector3(x*.192, -.128, 0), Vector3(.078, .25+.028*x*x, .112), x*32)
		for i in 11:
			var x := (i-5)/5.0
			_box("ffe07a", Vector3(x*.213, -.158, .049), Vector3(.012, .079, .012), x*31)
		_soft(ROSE, Vector3(0, -.061, 0), Vector3(.387, .094, .139))
		_stud(Vector3(0, -.061, .074), .044)
		_sew(Vector3(0, -.061, .068), .32, 8)
	)


func _duster() -> void:
	_handle(.316)
	_joint("head", Vector3(0, .344, 0), func() -> void:
		_oval(ROSE, Vector3(0, -.17, 0), Vector3(.198, .307, .133), 0, 14)
		for i in 12:
			var a := TAU*i/12
			var c: String = [MINT, "ffac89", ROSE, GOLD][i%4]
			var p := Vector3(.097*sin(a), -.163+.018*cos(i*3), .074*cos(a))
			_hank(c, p, Vector3(.105, .296, .098), 26*sin(a))
		_stud(Vector3(0, -.036, .115), .047)
		_tube(JADE, Vector3(0, -.008, 0), .092, .046, .077)
	)


func _wrinkle(p: Vector3) -> Vector3:
	var wave := 34*p.x+12*p.z
	return p+Vector3(.014*sin(19*p.z), .016*sin(wave)+.041*p.x, .012*sin(29*p.x))


func _cloth() -> void:
	_joint("head", Vector3.ZERO, func() -> void:
		var pillow := _pillow()
		_put(JADE, pillow, Vector3(0, .027, 0), Vector3(.193, .027, .149), Vector3(0, -7, 0))
		var scrap := Felt.box(Vector3(.37, .036, .268))
		scrap.subdivide_width = 23
		scrap.subdivide_depth = 11
		var data := scrap.get_mesh_arrays()
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for i in points.size():
			var p := points[i]
			var slope := .016*cos(34*p.x+12*p.z)
			normals[i] = (normals[i]-Vector3(34*slope+.041, 0, 12*slope)*normals[i].y).normalized()
			points[i] = _wrinkle(p)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		var fold := ArrayMesh.new()
		fold.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		_put(MINT, fold, Vector3(0, .058, 0))
		for i in 15:
			var x := (i-7)*.024
			_box(MILK, _wrinkle(Vector3(x, .077, .119)), Vector3(.008, .009, .032))
		_put(MINT, pillow, Vector3(-.045, .078, -.027), Vector3(.143, .028, .051), Vector3(-14, -29, 7))
	)

