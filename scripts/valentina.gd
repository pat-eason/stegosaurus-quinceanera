class_name Valentina
extends BirthdayGirl
## A velociraptor on her ninth coffee. Everything is symmetrical except her eyes.
## Holds a smile like it's holding the ceiling up.

const TEAL := Color("1f8d9b")
const MAGENTA := Color("d8246f")
const MANGO := Color("f6a821")
const ORANGE := Color("ef7a27")
const DOTS := Color("cfeee6")

## Shaking, from calm at 0 to several coffees at 1.
var coffee := 0.6
## Fans the crest evenly and holds still, for a photo.
var composed := false

var _dart := 0.0
var _dart_at := 0.0
var _glance := 0.0


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.55, 0.03))
	bone("chest", "hips", Vector3(0, 0.74, -0.05))
	var neck := chain("neck", "chest", [Vector3(0, 0.88, -0.075), Vector3(0, 0.99, -0.06)])
	bone("head", neck[-1], Vector3(0, 1.10, -0.055))
	bone("jaw", "head", Vector3(0, 1.055, -0.10))
	var tail := chain("tail", "hips", [Vector3(0, 0.50, 0.17), Vector3(0, 0.49, 0.32), Vector3(0, 0.54, 0.46), Vector3(0, 0.63, 0.57)])
	bone("plume", tail[-1], Vector3(0, 0.67, 0.61))
	for i in 5:
		bone("crest%d" % i, "head", Vector3((i - 2) * 0.03, 1.15, 0.03))
	bone("ruff", "chest", Vector3(0, 0.83, 0.02))
	var arms := {}
	var legs := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.095 * side, 0.76, -0.06), Vector3(0.145 * side, 0.61, -0.07), Vector3(0.165 * side, 0.46, -0.10)])
		bone("fan%d" % side, "arm%d_2" % side, Vector3(0.15 * side, 0.585, -0.04))
		legs[side] = chain("leg%d_" % side, "hips", [Vector3(0.095 * side, 0.52, 0.02), Vector3(0.115 * side, 0.31, -0.01), Vector3(0.125 * side, 0.10, 0.03)])
	finish_bones()
	gait = {"leg-1_1": 1.0, "leg1_1": -1.0}

	var scraps: Array[Color] = [Color("f4edd9"), Color("e0447f"), Color("f2a33a")]
	var dotted := cloth(TEAL, DOTS, 0.27, 19.0)
	var body := sew(dotted, 0.42, 6.0, scraps, [[Rect2(0.31, 0.06, 0.38, 0.62), 2]])
	var spine: Array[String] = ["head", "neck2", "neck1", "chest", "hips"]
	spine.append_array(tail)
	tube([[Vector3(0, 1.10, -0.045), 0.052, 0.052], [Vector3(0, 0.99, -0.06), 0.05, 0.05], [Vector3(0, 0.88, -0.075), 0.058, 0.058],
		[Vector3(0, 0.77, -0.06), 0.085, 0.08], [Vector3(0, 0.64, -0.03), 0.100, 0.105], [Vector3(0, 0.54, 0.05), 0.092, 0.095],
		[Vector3(0, 0.50, 0.17), 0.066, 0.066], [Vector3(0, 0.49, 0.31), 0.046, 0.046], [Vector3(0, 0.54, 0.46), 0.034, 0.034],
		[Vector3(0, 0.63, 0.57), 0.024, 0.024], [Vector3(0, 0.68, 0.62), 0.012, 0.012]], spine, body, 18, 4)

	var sleeve := sew(dotted, 0.18, 8.0, scraps, [])
	var stocking := sew(dotted, 0.27, 8.0, scraps, [[Rect2(-0.1, 0.33, 1.2, 0.11), 2]])
	var bone_white := Felt.material(BONE_WHITE, false)
	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		tube([[Vector3(0.085 * side, 0.785, -0.06), 0.020, 0.020], [Vector3(0.108 * side, 0.73, -0.062), 0.033, 0.033], [Vector3(0.145 * side, 0.61, -0.07), 0.027, 0.027],
			[Vector3(0.158 * side, 0.52, -0.088), 0.031, 0.031], [Vector3(0.167 * side, 0.43, -0.105), 0.026, 0.026]], arm, sleeve, 10, 3)
		var hand := holder(arm[2])
		# A mitten palm that fills the end of the sleeve.
		Felt.add(hand, Felt.ball(0.030), bone_white, Vector3(0.004 * side, -0.034, -0.007), Vector3(1.0, 1.05, 0.95))
		for finger in 2:
			Felt.add(hand, Felt.pill(0.021, 0.075), bone_white, Vector3((finger - 0.5) * 0.034, -0.062, -0.012), Vector3.ONE, Vector3(14, 0, (finger - 0.5) * 24))
		var chest := holder_at_origin("chest")
		Felt.button(chest, Vector3(0.126 * side, 0.755, -0.068), Vector3(0, 0, -78 * side), 0.034, WOOD)
		var fan := holder("fan%d" % side)
		for i in 4:
			feather(fan, [MAGENTA, MANGO, MAGENTA, MANGO][i], 0.17 - absf(i - 1.5) * 0.018, Vector3(0, 0, i * 0.008), Vector3(0, -58 * side, (180 + (i - 1.2) * 19) * 1.0))
		var leg: Array[String] = legs[side]
		tube([[Vector3(0.075 * side, 0.575, 0.03), 0.030, 0.035], [Vector3(0.10 * side, 0.51, 0.02), 0.058, 0.068], [Vector3(0.113 * side, 0.38, 0.0), 0.046, 0.050],
			[Vector3(0.117 * side, 0.30, -0.01), 0.042, 0.044], [Vector3(0.122 * side, 0.19, 0.015), 0.037, 0.038], [Vector3(0.125 * side, 0.06, 0.03), 0.046, 0.048]], leg, stocking, 12, 3)
		Felt.button(holder_at_origin("hips"), Vector3(0.153 * side, 0.515, 0.012), Vector3(0, 0, -90 * side), 0.037, WOOD)
		Felt.button(holder_at_origin(leg[1]), Vector3(0.158 * side, 0.305, -0.012), Vector3(0, 0, -90 * side), 0.032, WOOD)
		var foot := holder_at_origin(leg[2])
		Felt.add(foot, Felt.ball(0.08), dotted, Vector3(0.127 * side, 0.036, -0.015), Vector3(0.84, 0.46, 1.25))
		_toes(foot, Vector3(0.127 * side, 0.03, -0.112), 3, 0.05, 0.031)
		# The famous claw.
		Felt.add(foot, Felt.pill(0.024, 0.095), bone_white, Vector3(0.068 * side, 0.066, -0.075), Vector3.ONE, Vector3(-48, 0, 12 * side))
		flop("fan%d" % side, "fan%d" % side, 0.12, 1.6, 0.2, 0.1, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
		flop(arm[2], arm[2], 0.05, 2.4, 0.25, 0.08, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)

	_build_head(dotted)
	var ruff := holder("ruff")
	for i in 4:
		feather(ruff, [MAGENTA, MANGO, MANGO, MAGENTA][i], 0.115 - (i % 3) * 0.012, Vector3((i - 1.5) * 0.008, -0.030 * i, -0.012 + i * 0.016), Vector3(38 + i * 14, 0, (i - 1.5) * 18))
	var plume := holder("plume")
	for i in 6:
		feather(plume, [MANGO, MAGENTA, MANGO, MAGENTA, ORANGE, MAGENTA][i], 0.19 - absf(i - 2.5) * 0.014, Vector3.ZERO, Vector3(48, 0, (i - 2.5) * 27))
	flop("tail2", "tail4", 0.1, 2.0, 0.22, 0.06, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("plume", "plume", 0.14, 1.6, 0.2, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	for i in 5:
		flop("crest%d" % i, "crest%d" % i, 0.16, 2.6, 0.2, 0.0, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	merge_parts()


func _build_head(dotted: Material) -> void:
	var head := holder_at_origin("head")
	var jaw := holder_at_origin("jaw")
	Felt.add(head, Felt.ball(0.1), dotted, Vector3(0, 1.125, -0.055), Vector3(0.94, 0.92, 1.02))
	# A long, flat snout, a little wider at the tip.
	tube([[Vector3(0, 1.125, -0.05), 0.072, 0.062], [Vector3(0, 1.112, -0.16), 0.064, 0.046], [Vector3(0, 1.10, -0.28), 0.056, 0.036],
		[Vector3(0, 1.098, -0.36), 0.055, 0.036], [Vector3(0, 1.094, -0.405), 0.034, 0.022], [Vector3(0, 1.09, -0.415), 0.004, 0.004]], ["head"], dotted, 14, 3)
	tube([[Vector3(0, 1.055, -0.07), 0.060, 0.030], [Vector3(0, 1.04, -0.18), 0.058, 0.022], [Vector3(0, 1.035, -0.30), 0.050, 0.019],
		[Vector3(0, 1.036, -0.365), 0.046, 0.019], [Vector3(0, 1.038, -0.395), 0.004, 0.004]], ["jaw"], dotted, 14, 3)
	Felt.add(head, Felt.ball(0.1), Felt.material(Color("8f2741"), false), Vector3(0, 1.068, -0.20), Vector3(0.52, 0.22, 1.62))
	Felt.add(jaw, Felt.ball(0.05), Felt.material(Color("e8607f"), false), Vector3(0, 1.052, -0.22), Vector3(0.62, 0.2, 2.1))
	# Every tooth she has, all on show.
	var ivory := Felt.material(Color("fbf3dc"), false)
	for i in 15:
		var t := i / 14.0 * 2.0 - 1.0
		var bend := absf(t)
		var at := Vector3(sin(t * 1.5) * 0.056, 0, -0.385 + pow(bend, 2.2) * 0.255)
		var out := rad_to_deg(t * 1.35)
		Felt.add(head, Felt.pill(0.0125, 0.044), ivory, at + Vector3(0, 1.066, 0), Vector3(1, 1.0 + 0.2 * (i % 2), 0.75), Vector3(0, -out, 0))
		if i % 2 == 0:
			Felt.add(jaw, Felt.pill(0.0105, 0.036), ivory, at * Vector3(0.9, 1, 0.965) + Vector3(0, 1.052, 0), Vector3(1, 1, 0.75), Vector3(0, -out, 0))
	var dark := Felt.material(Color("0d4d58"), false)
	for side: int in [-1, 1]:
		Felt.add(head, Felt.ball(0.0095), dark, Vector3(0.022 * side, 1.127, -0.384), Vector3(1, 0.8, 1))
		# The corners of the smile, pulled up and pinned.
		Felt.add(head, Felt.ball(0.026), dotted, Vector3(0.066 * side, 1.082, -0.125), Vector3(0.8, 1, 1.1))
		Felt.button(head, Vector3(0.094 * side, 1.075, -0.06), Vector3(0, 0, -90 * side), 0.033, WOOD)
	# One eye has had more coffee than the other.
	add_eye(head, Vector3(-0.073, 1.185, -0.095), 0.079, Vector3(0.04, 0.22, 0))
	add_eye(head, Vector3(0.074, 1.18, -0.10), 0.050, Vector3(0.04, -0.22, 0))
	for i in 11:
		var angle := (i - 5) * 24.0
		var group := clampi(roundi((i - 5) / 2.2) + 2, 0, 4)
		var base: Vector3 = Vector3(0, 1.14, 0.03) - _rest["crest%d" % group]
		var color: Color = [ORANGE, MAGENTA, MANGO][0 if i == 5 else 1 + (i % 2)]
		var way := Vector3(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)), 0)
		feather(holder("crest%d" % group), color, 0.225 - 0.004 * absf(i - 5), base + way * 0.062, Vector3(8 if i % 2 else 2, 0, -angle))


## One of hers, gone astray. For scenes and photos.
static func loose_feather(color := MAGENTA, tall := 0.2) -> Node3D:
	var root := Node3D.new()
	feather(root, color, tall)
	return root


func act(delta: float) -> void:
	_dart_at -= delta
	if _dart_at <= 0.0: # Checks on something else. Everything, in fact.
		_dart_at = randf_range(0.35, 1.3)
		_dart = randf_range(-0.55, 0.55)
		_glance = randf_range(-0.12, 0.12)
	var buzz := sin(clock * 47.0) * 0.045 * coffee
	aim("chest", Vector3(sin(clock * 3.0) * 0.03, 0, buzz * 0.4))
	aim("neck1", Vector3(0, _dart * 0.4, 0))
	aim("head", Vector3(_glance + buzz * 0.5, _dart * 0.6, buzz))
	aim("jaw", Vector3(-0.03, 0, 0))
	for i in 4:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 4.2 - i * 0.7) * 0.10, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.75 + buzz, 0.10, 0.85, 0.2) # Clutching a list that isn't there.
	aim("leg1_3", Vector3(maxf(sin(clock * 15.0), 0.0) * 0.28 * (1.0 - stride), 0, 0)) # Tap tap tap tap.
	if cheering:
		hop(0.15)
		var way := 1.0 if _hop % 12 < 6 else -1.0
		aim("head", Vector3(0.22, 0, 0.16 * way))
		aim("jaw", Vector3(-0.5, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.3, 2.35, 0.3)
	elif sorry: # This was NOT on the schedule.
		aim("chest", Vector3(0.2, 0, buzz))
		aim("neck1", Vector3(0.25, 0, 0))
		aim("head", Vector3(-0.12, 0, buzz * 2.0))
		aim("jaw", Vector3(-0.62, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 2.2, 0.75, 1.5, 0.5)


func pose(delta: float) -> void:
	super(delta)
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.7, 0, 0))
	if composed:
		_spring_limit = 0.0
	else:
		_spring_limit = 1.0
