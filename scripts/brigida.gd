class_name Brigida
extends BirthdayGirl
## A brachiosaurus three seconds behind everybody else. Her neck gives up at the
## top and hangs, eyelids and all. She eats the flowers.

const BLUE := Color("4667d0")
const SKY := Color("7f9ae6")
const LILAC := Color("8a4fc0")
const DOTS := Color("dbe4fb")

## How long news takes to reach her. Photos can set it to 0.
var lag := 2.6
## A sunflower to chew on.
var snack := false
## How far her eyelids hang, from 0 to 1.
var sleepy := 0.34

var _news: Array = [] # Of [when, look].
var _seen := Vector3.INF
var _glad := 0.0
var _guilty := 0.0
var _sunflower: Node3D


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.55, 0.17))
	bone("chest", "hips", Vector3(0, 0.74, -0.09))
	var neck := chain("neck", "chest", [Vector3(0, 0.96, -0.14), Vector3(0, 1.20, -0.12), Vector3(0, 1.44, -0.14),
		Vector3(0, 1.62, -0.24), Vector3(0, 1.62, -0.38)])
	bone("head", neck[-1], Vector3(0, 1.50, -0.455))
	bone("jaw", "head", Vector3(0, 1.30, -0.455))
	var tail := chain("tail", "hips", [Vector3(0, 0.42, 0.33), Vector3(0, 0.28, 0.46), Vector3(0, 0.17, 0.60), Vector3(0, 0.10, 0.74)])
	var legs := {}
	for side: int in [-1, 1]:
		legs["front%d" % side] = chain("front%d_" % side, "chest", [Vector3(0.175 * side, 0.70, -0.12), Vector3(0.185 * side, 0.36, -0.12)])
		legs["back%d" % side] = chain("back%d_" % side, "hips", [Vector3(0.17 * side, 0.47, 0.20), Vector3(0.18 * side, 0.26, 0.20)])
	finish_bones()
	gait = {"front-1_1": 1.0, "back1_1": 1.0, "front1_1": -1.0, "back-1_1": -1.0}

	var scraps: Array[Color] = [Color("f3ead2"), Color("4f78dd"), Color("d9b27a")]
	var dotted := cloth(BLUE, DOTS)
	var body := sew(dotted, 0.72, 7.0, scraps, [
		[Rect2(0.36, 0.86, 0.28, 0.74), 1], [Rect2(0.42, 0.47, 0.16, 0.34), 1], [Rect2(0.06, 1.30, 0.20, 0.22), 1], [Rect2(0.80, 1.02, 0.12, 0.20), 4]])
	var spine: Array[String] = ["head"]
	for i in range(neck.size() - 1, -1, -1):
		spine.append(neck[i])
	spine.append_array(["chest", "hips"])
	spine.append_array(tail)
	tube([[Vector3(0, 1.47, -0.455), 0.075, 0.07], [Vector3(0, 1.585, -0.425), 0.082, 0.08], [Vector3(0, 1.665, -0.31), 0.088, 0.088],
		[Vector3(0, 1.60, -0.185), 0.086, 0.086], [Vector3(0, 1.44, -0.13), 0.092, 0.092], [Vector3(0, 1.28, -0.12), 0.088, 0.088],
		[Vector3(0, 1.11, -0.125), 0.102, 0.10], [Vector3(0, 0.95, -0.13), 0.115, 0.115], [Vector3(0, 0.80, -0.08), 0.185, 0.19],
		[Vector3(0, 0.67, 0.03), 0.225, 0.235], [Vector3(0, 0.55, 0.17), 0.205, 0.205], [Vector3(0, 0.41, 0.32), 0.135, 0.135],
		[Vector3(0, 0.27, 0.47), 0.092, 0.092], [Vector3(0, 0.16, 0.62), 0.062, 0.062], [Vector3(0, 0.09, 0.76), 0.038, 0.038],
		[Vector3(0, 0.07, 0.87), 0.008, 0.008]], spine, body, 24, 4)

	var front := sew(dotted, 0.5, 8.0, scraps, [[Rect2(-0.1, 0.14, 1.2, 0.17), 1], [Rect2(0.3, 0.42, 0.4, 0.12), 1]])
	var back := sew(dotted, 0.55, 8.0, scraps, [[Rect2(-0.1, 0.12, 1.2, 0.09), 4], [Rect2(-0.1, 0.24, 1.2, 0.08), 1]])
	for side: int in [-1, 1]:
		var fore: Array[String] = legs["front%d" % side]
		var hind: Array[String] = legs["back%d" % side]
		tube([[Vector3(0.165 * side, 0.76, -0.12), 0.055, 0.06], [Vector3(0.178 * side, 0.68, -0.12), 0.088, 0.095], [Vector3(0.18 * side, 0.52, -0.12), 0.080, 0.085],
			[Vector3(0.185 * side, 0.34, -0.12), 0.076, 0.08], [Vector3(0.185 * side, 0.18, -0.12), 0.082, 0.085], [Vector3(0.185 * side, 0.06, -0.125), 0.094, 0.10]], fore, front, 14, 3)
		tube([[Vector3(0.155 * side, 0.55, 0.19), 0.06, 0.07], [Vector3(0.175 * side, 0.45, 0.20), 0.100, 0.115], [Vector3(0.18 * side, 0.27, 0.20), 0.085, 0.09],
			[Vector3(0.18 * side, 0.15, 0.20), 0.083, 0.088], [Vector3(0.18 * side, 0.06, 0.195), 0.094, 0.10]], hind, back, 14, 3)
		for foot: Array in [[fore[1], Vector3(0.185 * side, 0.045, -0.145)], [hind[1], Vector3(0.18 * side, 0.045, 0.175)]]:
			var on := holder_at_origin(foot[0])
			Felt.add(on, Felt.ball(0.105), dotted, foot[1], Vector3(0.98, 0.46, 1.12))
			_toes(on, foot[1] + Vector3(0, -0.008, -0.105), 3, 0.062, 0.038)
		var chest := holder_at_origin("chest")
		Felt.button(chest, Vector3(0.258 * side, 0.70, -0.13), Vector3(0, 0, -90 * side), 0.052, WOOD)
		Felt.button(holder_at_origin("hips"), Vector3(0.268 * side, 0.45, 0.20), Vector3(0, 0, -90 * side), 0.05, WOOD)
		for spot: Array in [["neck1", Vector3(0.103, 0.99, -0.13), 0.036], ["neck3", Vector3(0.087, 1.40, -0.13), 0.042], ["neck4", Vector3(0.082, 1.61, -0.20), 0.04], ["neck5", Vector3(0.08, 1.61, -0.40), 0.04]]:
			Felt.button(holder_at_origin(spot[0]), Vector3(spot[1].x * side, spot[1].y, spot[1].z), Vector3(0, 0, -90 * side), spot[2], WOOD)

	_build_head()
	flop("tail1", "tail4", 0.14, 1.5, 0.25, 0.22, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("neck2", "head", 0.2, 3.0, 0.32, 0.10, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	merge_parts()
	_build_sunflower()


func _build_head() -> void:
	var head := holder_at_origin("head")
	var face := cloth(SKY, DOTS, 0.24, 20.0)
	# A long face, hung up by the back of the neck.
	Felt.add(head, Felt.ball(0.105), face, Vector3(0, 1.475, -0.475), Vector3(0.92, 1.12, 0.88))
	Felt.add(head, Felt.ball(0.1), face, Vector3(0, 1.375, -0.505), Vector3(0.72, 1.25, 0.70))
	Felt.add(head, Felt.ball(0.1), face, Vector3(0, 1.295, -0.515), Vector3(0.80, 0.66, 0.74))
	Felt.add(head, Felt.ball(0.07), Felt.material(Color("7d2f4e"), false), Vector3(0, 1.262, -0.492), Vector3(0.88, 0.5, 0.78))
	var dark := Felt.material(Color("22306f"), false)
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.0135), dark, Vector3(0.034 * side, 1.325, -0.578), Vector3(1, 1.25, 0.7))
		var eye := add_eye(head, Vector3(0.094 * side, 1.462, -0.540), 0.079 if side < 0 else 0.072, Vector3(-0.05, -0.18 * side, 0))
		eye.add_lid(Felt.material(LILAC, false), 0.5, 0.10 * side)
		Felt.add(head, Felt.ball(0.03), Felt.material(Color("a9a4ee"), false), Vector3(0.069 * side, 1.345, -0.533), Vector3(0.5, 1, 1))
	# The seam down her nose.
	var seam: Array[Transform3D] = []
	for i in 6:
		seam.append(Transform3D(Basis(Vector3.BACK, 0.12 * (1 if i % 2 else -1)), Vector3(0, 1.36 + i * 0.026, -0.579 + absf(i - 1.0) * 0.0045)))
	Felt.stitches(head, seam, Vector3(0.03, 0.007, 0.007))
	var jaw := holder_at_origin("jaw")
	Felt.add(jaw, Felt.ball(0.07), Felt.material(BONE_WHITE, false), Vector3(0, 1.243, -0.497), Vector3(0.92, 0.44, 0.88))


func _build_sunflower() -> void:
	_sunflower = Node3D.new()
	holder_at_origin("jaw").add_child(_sunflower)
	# Held in the corner of her mouth by the stem.
	var bite := Vector3(0.030, 1.268, -0.535)
	var tip := Vector3(0.135, 1.262, -0.605)
	var stem := Felt.add(_sunflower, Felt.pill(0.0085, bite.distance_to(tip) + 0.02), Felt.material(Color("5b8f45"), false), (bite + tip) / 2.0)
	stem.basis = Basis(Quaternion(Vector3.UP, (tip - bite).normalized()))
	var bloom := Node3D.new()
	_sunflower.add_child(bloom)
	bloom.position = tip
	bloom.basis = Basis(Quaternion(Vector3.UP, Vector3(0.45, 0.12, -1.0).normalized()))
	for i in 11:
		Felt.add(bloom, Felt.leaf(0.022, 0.080, 0.008), Felt.material(Color("f3b63f") if i % 2 else Color("f7cb57"), false)).basis = Basis(Vector3.UP, TAU * i / 11.0) * Basis(Vector3.RIGHT, PI / 2)
	Felt.add(bloom, Felt.ball(0.040), Felt.material(Color("6b3d25"), false), Vector3(0, 0.006, 0), Vector3(1, 0.42, 1))
	Felt.merge(_sunflower)
	_sunflower.visible = false


## She notices eventually.
func look_at_point(point: Vector3) -> void:
	if _news.is_empty() or _news[-1][1] != point:
		_news.append([clock, point])


func act(delta: float) -> void:
	while not _news.is_empty() and clock - _news[0][0] >= lag:
		_seen = _news.pop_front()[1]
	_glad = clampf(_glad + (delta if cheering else -delta * 2.0), 0.0, lag + 1.0)
	_guilty = clampf(_guilty + (delta if sorry else -delta * 2.0), 0.0, lag + 1.0)
	var drift := sin(clock * 0.7)
	aim("neck1", Vector3(0.03 * drift, 0, 0.06 * sin(clock * 0.5)))
	aim("neck3", Vector3(0, 0.12 * drift, 0.07 * sin(clock * 0.45 + 1.0)))
	aim("neck5", Vector3(0.06 * sin(clock * 0.8), 0, 0.10 * drift))
	aim("head", Vector3(0, 0.12 * sin(clock * 0.6), 0.06 * drift))
	aim("jaw", Vector3(0.10 + 0.06 * sin(clock * 1.3), 0, 0))
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.1 - i * 0.6) * 0.13, 0))
	if snack: # Slow, sideways, like a cow.
		aim("jaw", Vector3(0.16 + 0.14 * sin(clock * 4.0), 0.0, 0.16 * cos(clock * 4.0)))
	if _glad > lag: # Now she's got it.
		hop(0.09)
		aim("neck2", Vector3(0.10, 0, 0.18 * sin(clock * 5.0)))
		aim("neck4", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 0.8)))
		aim("head", Vector3(0.35, 0, 0.2 * sin(clock * 5.0 - 1.6)))
		aim("jaw", Vector3(0.75, 0, 0))
	elif _guilty > lag:
		aim("neck1", Vector3(-0.30, 0, 0))
		aim("neck3", Vector3(-0.35, 0.2, 0))
		aim("head", Vector3(-0.2, 0, 0.35))
		aim("jaw", Vector3(0.5, 0, 0))


func pose(delta: float) -> void:
	super(delta)
	if posing and not _news.is_empty():
		_seen = _news.pop_back()[1]
		_news.clear()
	var waking := 0.2 if _glad > lag or _guilty > lag else 0.0
	for eye in eyes:
		eye.target = _seen
		eye.droop = clampf(sleepy - waking + (0.35 if fmod(clock, 5.3) < 0.25 else 0.0), 0.0, 1.0)
	aim("jaw", _aims.get("jaw", Vector3.ZERO) + Vector3(mouth * 0.8, 0, 0))
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(mouth * 0.8, 0, 0))
	_sunflower.visible = snack
