class_name Renata
extends BirthdayGirl
## A T. rex who cries at weddings, birthdays and nice weather. Enormous head,
## enormous heart, arms that can't reach her own tears.

const RASPBERRY := Color("b92a55")
const ROSE := Color("e58a93")
const DOTS := Color("f6d3cc")
const TEAR := Color("4d9df0")

## Ribbon tears down both cheeks.
var crying := false
## The bottom lip, from a full frown at -1 to a brave, wobbly smile at 1.
var smile := -0.8


func _ready() -> void:
	bone("hips", "", Vector3(0, 0.42, 0.05))
	bone("chest", "hips", Vector3(0, 0.62, 0.02))
	bone("neck", "chest", Vector3(0, 0.80, 0.01))
	bone("head", "neck", Vector3(0, 0.92, -0.02))
	bone("jaw", "head", Vector3(0, 0.945, -0.10))
	for i in 5: # Around the bottom lip, from her right to her left.
		bone("lip%d" % i, "jaw", Vector3((i - 2) * 0.089, 0.902, -0.358 + 0.027 * (i - 2) ** 2))
	var tail := chain("tail", "hips", [Vector3(0, 0.31, 0.23), Vector3(0, 0.21, 0.37), Vector3(0, 0.13, 0.50)])
	var arms := {}
	var legs := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.165 * side, 0.73, -0.07), Vector3(0.205 * side, 0.645, -0.105)])
		legs[side] = chain("leg%d_" % side, "hips", [Vector3(0.165 * side, 0.41, 0.02), Vector3(0.185 * side, 0.22, -0.03)])
		bone("brow%d" % side, "head", Vector3(0.103 * side, 1.310, -0.237))
		chain("tear%d_" % side, "head", [Vector3(0.119 * side, 1.170, -0.260), Vector3(0.160 * side, 1.043, -0.321), Vector3(0.205 * side, 0.908, -0.280)])
	finish_bones()
	gait = {"leg-1_1": 0.8, "leg1_1": -0.8}

	var scraps: Array[Color] = [Color("f6e8cf"), Color("dd4f78"), Color("efa83c")]
	var dotted := cloth(RASPBERRY, DOTS, 0.27, 16.0)
	var body := sew(dotted, 1.1, 7.0, scraps, [[Rect2(0.355, 0.20, 0.29, 0.36), 2], [Rect2(0.68, 0.28, 0.15, 0.17), 1], [Rect2(0.03, 0.10, 0.18, 0.16), 2],
		[Rect2(0.83, 0.62, 0.15, 0.15), 1], [Rect2(0.42, 0.03, 0.16, 0.10), 1]])
	var spine: Array[String] = ["head", "neck", "chest", "hips"]
	spine.append_array(tail)
	_body(spine, body)

	var sleeve := sew(dotted, 0.2, 9.0, scraps, [])
	var trouser := sew(dotted, 0.72, 9.0, scraps, [[Rect2(0.36, 0.13, 0.30, 0.13), 1], [Rect2(0.70, 0.27, 0.2, 0.10), 1]])
	for side: int in [-1, 1]:
		var arm: Array[String] = arms[side]
		tube([[Vector3(0.117 * side, 0.764, -0.043), 0.035, 0.035], [Vector3(0.164 * side, 0.715, -0.075), 0.046, 0.046], [Vector3(0.205 * side, 0.645, -0.105), 0.031, 0.031],
			[Vector3(0.212 * side, 0.575, -0.125), 0.031, 0.031]], arm, sleeve, 10, 3)
		var hand := holder_at_origin(arm[1])
		for finger in 2:
			Felt.add(hand, Felt.pill(0.019, 0.062), Felt.material(BONE_WHITE, false), Vector3(0.212 * side + (finger - 0.5) * 0.031, 0.545, -0.133), Vector3.ONE, Vector3(16, 0, (finger - 0.5) * 22))
		Felt.add(holder_at_origin("chest"), Felt.ball(0.054), dotted, Vector3(0.160 * side, 0.728, -0.071))
		Felt.button(holder_at_origin(arm[0]), Vector3(0.183 * side, 0.727, -0.120), Vector3(-92, 0, -23 * side), 0.038, WOOD)
		var leg: Array[String] = legs[side]
		tube([[Vector3(0.12 * side, 0.50, 0.04), 0.08, 0.09], [Vector3(0.162 * side, 0.41, 0.02), 0.132, 0.15], [Vector3(0.18 * side, 0.28, -0.02), 0.115, 0.125],
			[Vector3(0.185 * side, 0.216, -0.03), 0.100, 0.106], [Vector3(0.185 * side, 0.176, -0.03), 0.107, 0.113],
			[Vector3(0.185 * side, 0.142, -0.03), 0.096, 0.101], [Vector3(0.185 * side, 0.06, -0.03), 0.105, 0.115]], leg, trouser, 16, 4)
		Felt.button(holder_at_origin(leg[0]), Vector3(0.293 * side, 0.40, 0.01), Vector3(0, 0, -84 * side), 0.048, WOOD)
		Felt.button(holder_at_origin(leg[1]), Vector3(0.253 * side, 0.209, -0.112), Vector3(-92, 0, -42 * side), 0.042, WOOD)
		var foot := holder_at_origin(leg[1])
		Felt.add(foot, Felt.ball(0.125), dotted, Vector3(0.187 * side, 0.052, -0.055), Vector3(0.92, 0.44, 1.18))
		_toes(foot, Vector3(0.187 * side, 0.036, -0.185), 4, 0.090, 0.038)
		flop(arm[0], arm[1], 0.08, 2.6, 0.25, 0.08, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)

	_build_head(dotted, scraps)
	flop("tail1", "tail3", 0.14, 1.7, 0.25, 0.2, SkeletonModifier3D.BONE_DIRECTION_PLUS_Z)
	flop("tear-1_2", "tear-1_3", 0.08, 6.0, 0.65, 0.08, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	flop("tear1_2", "tear1_3", 0.08, 6.0, 0.65, 0.08, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)
	merge_parts()


# Space the rings by hand around the tight bend above the tail.
func _body(spine: Array[String], cotton: ShaderMaterial) -> void:
	var back := [
		[Vector3(0, 0.93, 0.106)], [Vector3(0, 0.812, 0.141)], [Vector3(0, 0.726, 0.177)],
		[Vector3(0, 0.640, 0.222)], [Vector3(0, 0.554, 0.257)], [Vector3(0, 0.466, 0.281)],
		[Vector3(0, 0.363, 0.326)], [Vector3(0, 0.245, 0.451)], [Vector3(0, 0.145, 0.551)], [Vector3(0, 0.078, 0.63)]]
	var belly := [
		[Vector3(0, 0.93, -0.112), 0.11], [Vector3(0, 0.81, -0.137), 0.14], [Vector3(0, 0.697, -0.18), 0.183],
		[Vector3(0, 0.54, -0.220), 0.222], [Vector3(0, 0.37, -0.206), 0.243], [Vector3(0, 0.234, -0.069), 0.201],
		[Vector3(0, 0.143, 0.204), 0.126], [Vector3(0, 0.10, 0.368), 0.082], [Vector3(0, 0.059, 0.507), 0.045], [Vector3(0, 0.062, 0.63), 0.008]]
	var marks: Array[float] = [0.0, 1.0, 2.65, 4.42, 5.9, 6.75, 7.86]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 28
	const STEPS := 5
	var count := (back.size() - 1) * STEPS + 1
	var length := 0.0
	var last := Vector3.ZERO
	for r in count:
		var t := float(r) / STEPS
		var top := _ring_center(back, t)
		var bottom := _ring_center(belly, t)
		var center := (top + bottom) * 0.5
		var width := _ring_size(belly, t, 1)
		var skin := _weights(spine, marks, t)
		if r > 0:
			length += last.distance_to(center)
		last = center
		for i in SIDES + 1:
			var u := float(i) / SIDES
			var a := TAU * (u - 0.5)
			var point := (bottom - center) * cos(a) + Vector3.RIGHT * width * sin(a)
			var wrinkle := 0.012 * sin(length * 54.0 + sin(a)) * (1.0 - smoothstep(3.5, 5.5, t))
			tool.set_uv(Vector2(u, length))
			tool.set_bones(skin[0])
			tool.set_weights(skin[1])
			tool.add_vertex(center + point * (1.0 + wrinkle))
	_panel(tool, SIDES + 1, count, cotton, skeleton)


func _build_head(dotted: ShaderMaterial, scraps: Array[Color]) -> void:
	var head := holder_at_origin("head")
	# Plain face inset, two mended cheeks, a bridge and a patch on the back.
	var cotton := sew(dotted, 1.6, 0.0, [RASPBERRY, scraps[0], scraps[2]], [
		[Rect2(0.27, -0.1, 0.46, 1.1), 4], [Rect2(0.294, 0.440, 0.100, 0.248), 1],
		[Rect2(0.606, 0.440, 0.100, 0.248), 1], [Rect2(0.447, 0.407, 0.106, 0.093), 1],
		[Rect2(0.03, 0.28, 0.15, 0.20), 1]])
	_skull(head, cotton)
	var socket := Felt.material(Color("901d43"), false)
	var dark := Felt.material(Color("551029"), false)
	for side: int in [-1, 1]:
		Felt.button(head, Vector3(0.246 * side, 1.045, -0.102), Vector3(-90, 0, -75 * side), 0.046, WOOD)
		var at := Vector3(0.105 * side, 1.244, -0.231)
		var radius := 0.071 if side < 0 else 0.051
		var tilt := Vector3(0.06, -0.32 * side, 0)
		Felt.add(head, Felt.ball(radius), socket, at + Vector3(-0.008 * side, 0, 0.025), Vector3(1.23, 1.23, 0.91), Vector3(0, -20 * side, 0))
		Felt.add(head, Felt.hoop(radius * 0.91, radius * 1.22), Felt.material(RASPBERRY, false), at, Vector3.ONE, Vector3(90, -20 * side, 0))
		var eye := add_eye(head, at, radius, tilt)
		eye.scale.z = 1.32
		# Keep the shiny eyes round even in her close-ups.
		for part in eye.get_children():
			if part is MeshInstance3D and part.mesh is SphereMesh:
				part.mesh.radial_segments = 20
				part.mesh.rings = 10
				if part.material_override.emission_enabled:
					part.material_override = part.material_override.duplicate()
					part.material_override.emission_energy_multiplier = 0.32
		# Thick by her nose, turned down at the far end.
		tube([[Vector3(0.042 * side, 1.339, -0.166), 0.002, 0.002], [Vector3(0.055 * side, 1.322, -0.227), 0.014, 0.014],
			[Vector3(0.093 * side, 1.305, -0.255), 0.017, 0.014], [Vector3(0.143 * side, 1.291, -0.231), 0.012, 0.011],
			[Vector3(0.165 * side, 1.294, -0.192), 0.002, 0.002]], ["brow%d" % side], Felt.material(Color("2a1a22"), false), 9, 3)
		Felt.add(head, Felt.ball(0.019), dark, Vector3(0.052 * side, 1.099, -0.389), Vector3(1, 0.91, 0.55), Vector3(16, -14 * side, 0))
		# Two blunt teeth. She's never used them on anybody.
		Felt.add(head, Felt.pill(0.028, 0.090), Felt.material(BONE_WHITE, false), Vector3(0.096 * side, 0.965, -0.339), Vector3(1, 1, 0.83), Vector3(-8, 0, 6 * side))
		var tears: Array[String] = ["tear%d_1" % side, "tear%d_2" % side, "tear%d_3" % side]
		tube([[at + Vector3(0, -0.025, -0.014), 0.009, 0.007], [_rest[tears[0]], 0.021, 0.013],
			[Vector3(0.136 * side, 1.12, -0.316), 0.025, 0.016], [_rest[tears[1]], 0.027, 0.015],
			[_rest[tears[2]], 0.031, 0.013], [_rest[tears[2]] + Vector3(0.031 * side, -0.076, -0.013), 0.037, 0.019],
			[_rest[tears[2]] + Vector3(0.035 * side, -0.116, -0.010), 0.001, 0.001]], tears, Felt.material(TEAR, false), 10, 3)
	# A corded hem follows the arch over the two teeth.
	var hem := []
	var stitches: Array[Transform3D] = []
	for i in range(-11, 12):
		var a := i * 0.102
		var y := 0.879 + 0.134 * pow(cos(a), 2.3)
		var at := Vector3(0.229 * sin(a), y, -0.025 - 0.370 * cos(a))
		var radius := 0.015 if absi(i) < 11 else 0.002
		hem.append([at, radius, radius])
		if absi(i) >= 10:
			continue
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, PI / 2 - 0.62 * sin(2 * a))
		stitches.append(Transform3D(turn, at + Vector3(sin(a) * 0.013, -0.002, -cos(a) * 0.015)))
	tube(hem, ["head"], Felt.material(Color("bd3657"), false), 9, 2)
	Felt.stitches(head, stitches, Vector3(0.021, 0.005, 0.005))
	_pout()


# Cut a grid into triangles. The jaw carries its own skin weights.
func _panel(tool: SurfaceTool, columns: int, rows: int, mat: Material, parent: Node3D) -> void:
	for r in rows - 1:
		for c in columns - 1:
			var i := r * columns + c
			for index: int in [i, i + columns, i + 1, i + 1, i + columns, i + columns + 1]:
				tool.add_index(index)
	tool.generate_normals()
	Felt.add(parent, tool.commit(), mat)


func _skull(head: Node3D, cotton: ShaderMaterial) -> void:
	# Height, width, depth, extra snout, lift at the nose, distance along the seam.
	var rows := [
		[1.432, 0, 0, 0, 0, 0], [1.427, 0.070, 0.070, 0, 0, 0.07],
		[1.404, 0.128, 0.128, 0, 0, 0.132], [1.366, 0.170, 0.170, 0, 0, 0.190],
		[1.312, 0.203, 0.201, 0, 0, 0.254], [1.248, 0.224, 0.219, 0, 0, 0.322],
		[1.185, 0.240, 0.228, 0.017, 0, 0.39], [1.141, 0.249, 0.231, 0.068, 0.015, 0.453],
		[1.098, 0.255, 0.232, 0.118, 0.033, 0.512], [1.047, 0.255, 0.225, 0.144, 0.049, 0.566],
		[0.989, 0.254, 0.206, 0.174, 0.076, 0.617], [0.941, 0.247, 0.172, 0.204, 0.104, 0.659],
		[0.903, 0.239, 0.138, 0.236, 0.124, 0.688], [0.879, 0.229, 0.106, 0.264, 0.134, 0.71],
		[0.870, 0.217, 0.080, 0.272, 0.137, 0.74], [0.878, 0.198, 0.065, 0.206, 0.092, 0.81],
		[0.903, 0, 0, 0, 0, 0.93]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 48
	for row: Array in rows:
		for i in SIDES + 1:
			var u := float(i) / SIDES
			var a := TAU * (u - 0.5)
			var front := maxf(cos(a), 0.0)
			var y: float = row[0] + row[4] * pow(front, 2.3)
			var z: float = -0.025 - row[2] * cos(a) - row[3] * front
			tool.set_uv(Vector2(u, row[5]))
			tool.add_vertex(Vector3(row[1] * sin(a), y, z))
	_panel(tool, SIDES + 1, rows.size(), cotton, head)
	var seam: Array[Transform3D] = []
	var cord := []
	for i in 11:
		var d := 0.032 * i
		var r := 0
		while rows[r + 1][5] < d:
			r += 1
		var t := inverse_lerp(rows[r][5], rows[r + 1][5], d)
		var y := lerpf(rows[r][0], rows[r + 1][0], t)
		var z := lerpf(rows[r][2], rows[r + 1][2], t)
		var at := Vector3(0, y, -0.025 - z)
		cord.append([at, 0.007, 0.007])
		seam.append(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.005 * cos(d * 5), -0.005 * sin(d * 5))))
	tube(cord, ["head"], Felt.material(Color("a22348"), false), 7, 2)
	Felt.stitches(head, seam, Vector3(0.029, 0.008, 0.008))


func _pout() -> void:
	var names: Array[String] = ["lip0", "lip1", "lip2", "lip3", "lip4"]
	var marks: Array[float] = [-0.178, -0.089, 0.0, 0.089, 0.178]
	# Roll the edge of the lower jaw over twice, then tuck it underneath.
	var section := [Vector2(0.095, 0.0), Vector2(0.119, 0.031), Vector2(0.232, 0.034),
		Vector2(0.318, 0.034), Vector2(0.349, 0.046), Vector2(0.378, 0.040), Vector2(0.397, 0.022),
		Vector2(0.402, 0.0), Vector2(0.397, -0.023), Vector2(0.381, -0.038), Vector2(0.354, -0.044),
		Vector2(0.360, -0.061), Vector2(0.338, -0.080), Vector2(0.304, -0.083), Vector2(0.226, -0.074),
		Vector2(0.140, -0.054), Vector2(0.109, -0.032), Vector2(0.095, 0.0)]
	var lip := SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 48
	for p: Vector2 in section:
		for i in STEPS + 1:
			var a := PI * (float(i) / STEPS - 0.5)
			var x := 0.218 * sin(a)
			var puff := pow(cos(a), 0.57) * (1.06 - 0.065 * cos(a * 15.0))
			var z := -0.155 - (p.x - 0.155) * pow(cos(a), 0.93) - 0.004 * cos(a * 15.0) * puff
			var skin := _weights(names, marks, x)
			lip.set_bones(skin[0])
			lip.set_weights(skin[1])
			lip.add_vertex(Vector3(x, 0.892 + p.y * puff + 0.005 * pow(sin(a), 4.0), z))
	_panel(lip, STEPS + 1, section.size(), Felt.material(ROSE, false), skeleton)
	# Dark lining stretches between the muzzle and the lip.
	var lining := SurfaceTool.new()
	lining.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roof := _weights(["head"], [], 0)
	for i in 4:
		for j in STEPS + 1:
			var a := TAU * (float(j) / STEPS - 0.5)
			var x := sin(a) * 0.186
			var skin := _weights(names, marks, x) if i >= 2 else roof
			lining.set_bones(skin[0])
			lining.set_weights(skin[1])
			var front := maxf(cos(a), 0.0)
			var y: float = [0.973 + 0.090 * front, 0.915 + 0.112 * front, 0.909, 0.893][i]
			var z: float = -0.174 - 0.063 * cos(a) - [0.086, 0.093, 0.044, 0.035][i] * front
			lining.add_vertex(Vector3(x, y, z))
	_panel(lining, STEPS + 1, 4, Felt.material(Color("4d1026"), false), skeleton)
	Felt.add(holder_at_origin("lip2"), Felt.ball(0.09), Felt.material(Color("ee6f86"), false), Vector3(0, 0.922, -0.267), Vector3(1.1, 0.27, 0.91))


func act(_delta: float) -> void:
	# A sniffle every few seconds: up fast, down in two sobs.
	var sniff := fmod(clock, 3.4)
	var sob := (sin(sniff * 16.0) * exp(-sniff * 2.2)) * (1.0 if crying or sorry else 0.35)
	aim("hips", Vector3(0, 0, sin(clock * 1.3) * 0.04))
	aim("chest", Vector3(0.10 * sob, 0, 0))
	aim("neck", Vector3(-0.08 + 0.16 * sob, 0, sin(clock * 1.1) * 0.06))
	aim("head", Vector3(-0.05 + 0.10 * sob, sin(clock * 0.8) * 0.12, 0.05 * sin(clock * 0.9)))
	aim("jaw", Vector3(-0.115 - 0.10 * absf(sob), 0, 0))
	for i in 3:
		aim("tail%d" % (i + 1), Vector3(0, sin(clock * 1.6 - i * 0.6) * 0.12, 0))
	for side: int in [-1, 1]:
		aim_arm(side, 0.35 + 0.2 * sob, 0.12, 0.5, 0.1)
	if cheering: # Happiest tears in the room.
		hop(0.13)
		aim("head", Vector3(0.14, 0, 0.12 * (1.0 if _hop % 12 < 6 else -1.0)))
		aim("jaw", Vector3(-0.32, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.6 + sin(clock * 24.0 + side) * 0.35, 1.7, 0.3)
	elif sorry: # Face down on the floor, as usual.
		aim("hips", Vector3(-0.42, 0, 0))
		aim("chest", Vector3(-0.38, 0, 0))
		aim("neck", Vector3(-0.35, 0, 0.06 * sin(clock * 9.0)))
		aim("head", Vector3(0.45, 0, 0))
		aim("jaw", Vector3(-0.25, 0, 0))
		for side: int in [-1, 1]: # The legs stay under her.
			aim("leg%d_1" % side, Vector3(0.42, 0, 0))
			aim_arm(side, 1.1, 0.3, 0.7)
		aim("tail1", Vector3(0.5, 0, 0))


func pose(delta: float) -> void:
	super(delta)
	turn("jaw", _poses.get("jaw", Vector3.ZERO) + Vector3(-mouth * 0.5, 0, 0))
	var want := smile
	if cheering:
		want = 0.9
	elif sorry:
		want = -1.0
	var grin := maxf(want, 0.0)
	for i in 5: # The corners lead and the middle does the opposite, wobbling.
		var out := absf(i - 2) / 2.0
		var curve := lerpf(-0.035, 0.046, out * out) * want
		var wobble := sin(clock * 31.0 + i * 2.1) * 0.0045
		shift("lip%d" % i, Vector3(0.004 * (i - 2) * grin, curve + wobble, -0.021 * out * grin))
	for side: int in [-1, 1]:
		turn("brow%d" % side, Vector3(0, 0, -side * (0.12 + 0.14 * sin(clock * 1.7) * 0.3)))
		var lift := (0.017 if side < 0 else 0.0) + 0.006 * grin + 0.004 * sin(clock * 2.1)
		shift("brow%d" % side, Vector3(0, lift, -0.008 if side < 0 else 0.0))
		# The corners of a grin push the ribbons out.
		shift("tear%d_3" % side, Vector3(0.017 * side, 0, -0.040) * grin * (1.0 - 0.75 * mouth))
		var weep := 1.0 if crying or cheering or sorry else 0.0001
		skeleton.set_bone_pose_scale(skeleton.find_bone("tear%d_1" % side), Vector3.ONE * weep)


## Where Pepita stands, in Renata's own space.
func perch() -> Vector3:
	return Vector3(0, 1.422, -0.025)
