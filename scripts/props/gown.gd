class_name Gown
extends Node3D
## Estela's quinceañera gown. It hangs from her bones and flares when she spins.

const CLOTHS: Array[Color] = [Color("ee7f9f"), Color("f3b63f"), Color("58b3b0"), Color("9272bd"), Color("e2694f")]
const TRIMS: Array[Color] = [Color("fff3dc"), Color("f3b63f"), Color("b91d62"), Color("8fd0e6")]
const BOWS := 3
const CROWNS := 3

var _actor: Estela
## The crown she wears without a gown.
var _everyday: Node3D
var _pins: Array[BoneAttachment3D] = []
var _skirt: Node3D
var _bell: bool
var _lace: Material
var _thread: Color
var _check: Material
var _print: Material
var _ribbon: Material
var _last: Vector3
var _yaw: float
var _phase := 0.0
var _motion := Vector2.ZERO
var _velocity := Vector2.ZERO


## Dresses Estela. Call it again to change the look. `look` has: skirt "slim"
## or "bell", and cloth, trim, bow and crown as positions in the lists above.
func wear(estela: Estela, look: Dictionary) -> void:
	_clear()
	_actor = estela
	_everyday = _actor.find_child("Crown", true, false)
	if _everyday:
		_everyday.visible = false
	_last = _actor.global_position
	_yaw = _actor.global_rotation.y
	_phase = 0.0
	_motion = Vector2.ZERO
	_velocity = Vector2.ZERO
	_bell = look.get("skirt", "slim") == "bell"
	var color := CLOTHS[look.get("cloth", 0)]
	var edge := TRIMS[look.get("trim", 0)]
	var pale := color.lightened(0.58)
	_thread = color.darkened(0.44) if edge.get_luminance() > 0.45 else Felt.THREAD_COLOR
	_lace = Felt.material(edge, false)
	_check = Felt.patterned(Felt.Pattern.GINGHAM, pale, color.darkened(0.14), 9.0)
	_print = Felt.patterned(Felt.Pattern.FLORAL, color, Color("fff3dc"), 7.5, false, color.darkened(0.33))
	_ribbon = Felt.patterned(Felt.Pattern.DOTS, Color("b91d52"), pale, 13.0)
	_skirt = Node3D.new()
	_pin("hips").add_child(_skirt)
	_skirt.position = Vector3(0, 0.31, 0.07)
	_tier(0, _print)
	_tier(1, _check)
	_tier(2, _print)
	var chest := _pin("chest")
	_bodice(chest)
	match int(look.get("bow", 0)):
		0:
			_bow(_skirt, Vector3(0, 0.018, 0.243), 1.0, Vector3(-52, 0, 0))
		1:
			for side: int in [-1, 1]:
				_bow(chest, Vector3(0.313 * side, 0.12, -0.09), 0.53, Vector3(-23, 120 * side, 10 * side))
		2:
			_sash()
	_crown(_pin("head"), look.get("crown", 0))


func _pin(bone: String) -> Node3D:
	var pin := _actor.holder(bone)
	_pins.append(pin)
	return pin


func _exit_tree() -> void:
	_clear()


func _clear() -> void:
	for pin in _pins:
		if is_instance_valid(pin):
			pin.visible = false
			pin.queue_free()
	_pins.clear()
	if is_instance_valid(_everyday):
		_everyday.visible = true
	_skirt = null


func _process(delta: float) -> void:
	if not Pace.ticks(delta) or Pace.delta <= 0.0 or not is_instance_valid(_skirt):
		return
	var dt := Pace.delta
	var yaw := _actor.global_rotation.y
	var spin := clampf(angle_difference(_yaw, yaw) / dt / 9.0, -1.0, 1.0)
	_yaw = yaw
	var travel := _last.distance_to(_actor.global_position)
	_last = _actor.global_position
	_phase += travel * 7.0
	# Spring the spread and sideways lag independently, including across the yaw wrap.
	var target := Vector2(absf(spin), sin(_phase) * minf(travel / dt, 1.0) - spin)
	var steps := ceili(dt / 0.016)
	for i in steps:
		_velocity += ((target - _motion) * 116.0 - _velocity * 10.0) * (dt / steps)
		_motion += _velocity * (dt / steps)
	var flare := _motion.x
	_skirt.scale = Vector3(1.0 + flare * 0.23, 1.0 - flare * 0.17, 1.0 + flare * 0.09)
	_skirt.rotation = Vector3(0.073 * flare, _motion.y * 0.23, -_motion.y * 0.064)


# Gather the front behind the arms and scoop out a saddle for the tail.
func _point(tier: int, angle: float, t: float) -> Vector3:
	var back := cos(angle)
	var fold := cos(angle * (18 if _bell else 12) + tier * 1.7 + t * 0.5)
	var r := Vector3(0.09, 0.294, 0.336)[tier]
	var outer := Vector3(0.426, 0.467, 0.49)[tier]
	if _bell:
		r = Vector3(0.09, 0.394, 0.551)[tier]
		outer = Vector3(0.565, 0.73, 0.835)[tier]
	var radius := lerpf(r, outer, sin(t * 1.39)) + fold * t * (0.036 if _bell else 0.022)
	var y := 0.949 - 0.245 * tier - 0.31 * pow(t, 1.42) + 0.018 * t * fold
	y += smoothstep(0.89, 1.0, t) * 0.014 * cos(angle * (36 if _bell else 24))
	var z := back * radius * (1.0 if _bell else 1.19)
	if back < 0:
		var sweep := smoothstep(0.34, 0.79, absf(sin(angle)) * radius)
		z = back * (0.21 + 0.025 * tier + 0.26 * sweep)
	else:
		var notch := smoothstep(0.48, 0.94, back)
		z = lerpf(z, minf(z, 0.18 + 0.15 * tier + t * 0.10 + 0.10 * tier * t), notch)
		y = lerpf(y, y * 0.41 + 0.067, notch * smoothstep(0.08, 0.32, z))
	return Vector3(sin(angle) * radius, y - 0.85, z)


func _tier(tier: int, fabric: Material) -> void:
	var count := 108 if _bell else 72
	var seam: Array[Transform3D] = []
	for lace: bool in [false, true]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array[float] = [0.0, 0.22, 0.44, 0.62, 0.78, 0.89]
		if lace:
			rows = [0.89, 0.98, 1.0]
		for row in rows.size():
			for i in count + 1:
				var a := TAU * i / count
				var p := _point(tier, a, rows[row])
				tool.set_uv(Vector2(float(i) / count, rows[row]))
				tool.add_vertex(p)
				if row > 0 and i > 0:
					var k := row * (count + 1) + i
					for index: int in [k - count - 2, k - count - 1, k - 1, k - count - 1, k, k - 1]:
						tool.add_index(index)
				if lace and row == 0 and i < count and i % 2 == 0:
					var along := _point(tier, a + 0.025, 0.89) - _point(tier, a - 0.025, 0.89)
					seam.append(Transform3D(Basis(Quaternion(Vector3.RIGHT, along.normalized())), p))
		tool.generate_normals()
		Felt.add(_skirt, tool.commit(), _lace if lace else fabric)
	Felt.stitches(_skirt, seam, Vector3(0.043, 0.017, 0.017), _thread)


func _bodice(chest: Node3D) -> void:
	Felt.add(chest, Felt.ball(0.352), _check, Vector3(0, 0.014, 0.08), Vector3(1, 1, 1.16))
	var collar := Vector3(0, 0.17, -0.15)
	Felt.add(chest, Felt.lathe([Vector2(0.135, 0.08), Vector2(0.25, 0.02),
		Vector2(0.338, -0.11)], 14, 0.024), _lace, collar, Vector3.ONE, Vector3(-37, 0, 0))
	Felt.add(chest, Felt.lathe([Vector2(0.14, 0.095), Vector2(0.245, 0.04),
		Vector2(0.31, -0.059)], 14, 0.022), _print, collar, Vector3.ONE, Vector3(-37, 0, 0))
	var puff := Felt.lathe([Vector2(0, 0.22), Vector2(0.13, 0.17), Vector2(0.18, 0.08),
		Vector2(0.175, -0.025), Vector2(0.123, -0.09)], 9, 0.018)
	var cuff := Felt.lathe([Vector2(0.134, -0.068), Vector2(0.137, -0.099), Vector2(0.155, -0.13)], 10, 0.015)
	for leg: String in ["leg_fl", "leg_fr"]:
		var arm := _pin(leg)
		Felt.add(arm, puff, _print)
		Felt.add(arm, cuff, _lace)
		Felt.stitch_ring(arm, Vector3(0, -0.088, 0), 0.14, 17, Vector3(0.03, 0.011, 0.012))
	Felt.button(chest, Vector3(0, -0.032, -0.324), Vector3(-70, 0, 0), 0.068, Color("f4ac2a"))


func _bow(parent: Node3D, at: Vector3, size: float, angle: Vector3) -> void:
	var bow := Node3D.new()
	parent.add_child(bow)
	bow.position = at
	bow.rotation_degrees = angle
	bow.scale = Vector3.ONE * size
	var tail := Felt.leaf(0.076, 0.29, 0.024)
	var loop := Felt.lathe([Vector2(0, 0.31), Vector2(0.12, 0.28), Vector2(0.149, 0.22),
		Vector2(0.075, 0.09), Vector2(0.04, 0)], 5, 0.016)
	for side: int in [-1, 1]:
		Felt.add(bow, loop, _ribbon, Vector3.ZERO, Vector3(1, 1, 0.55), Vector3(0, 0, -76 * side))
		Felt.add(bow, tail, _lace, Vector3.ZERO, Vector3.ONE, Vector3(0, 90, 145 * side))
	Felt.button(bow, Vector3(0, 0, 0.065), Vector3(90, 0, 0), 0.087, Color("ffbd36"))


func _sash() -> void:
	for side: int in [-1, 1]:
		Felt.button(_skirt, Vector3(side * 0.174, 0.103, 0.02), Vector3(0, 0, -18 * side), 0.059, Color("ffbd36"))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 17:
			var t := i / 16.0
			var x := 0.17 + sin(t * 2.12) * (0.47 if _bell else 0.24)
			var y := 0.095 - 0.73 * pow(t, 1.55)
			var z := 0.01 + t * (0.83 if _bell else 0.70)
			for j in 3:
				var w := (j - 1) * (0.058 + t * 0.029)
				var p := Vector3(side * x + w, y + 0.018 * sin(14 * t) - side * w * 0.54, z - side * w * 0.5)
				if i == 16 and j == 1:
					p += Vector3(0, 0.08, -0.04)
				tool.add_vertex(p)
				if i and j:
					var k := i * 3 + j
					for index: int in [k - 4, k - 3, k - 1, k - 3, k, k - 1]:
						tool.add_index(index)
		tool.generate_normals()
		Felt.add(_skirt, tool.commit(), _ribbon)


func _crown(head: Node3D, style: int) -> void:
	var hat := Node3D.new()
	head.add_child(hat)
	hat.position = Vector3(0, 0.203, 0.012)
	var gold := Felt.material(Color("ffb52d"), false)
	if style == 2:
		hat.position.x = 0.073
		hat.rotation.z = -0.49
		hat.scale = Vector3.ONE * 0.69
	Felt.add(hat, Felt.tube(0.114, 0.128, 0.06), gold)
	var petals: Array[Transform3D] = []
	var tips: Array[Transform3D] = []
	var count := 9 if style == 0 else 7
	for i in count:
		var a := PI + TAU * i / count
		var b := Basis(Vector3.UP, a)
		var p := b.z * 0.125
		if style == 0:
			for j in 5:
				var face := b * Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, TAU * j / 5)
				petals.append(Transform3D(face, p + face.x * 0.034))
			tips.append(Transform3D(b, p * 1.17 + Vector3.UP * 0.019))
		else:
			var h := 0.102 + (0.185 * pow(maxf(0, -cos(a)), 2) if style == 1 else 0.0)
			petals.append(Transform3D(b.scaled(Vector3(1, h, 1)), p))
			tips.append(Transform3D(b, p + Vector3.UP * h))
	if style == 0:
		Felt.stitches(hat, petals, Vector3(0.066, 0.046, 0.046), Color("ff91ad"))
	else:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Felt.leaf(0.062, 1, 0.027)
		many.instance_count = petals.size()
		for i in petals.size():
			many.set_instance_transform(i, petals[i].rotated_local(Vector3.UP, PI / 2))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = gold
		hat.add_child(node)
	Felt.stitches(hat, tips, Vector3.ONE * 0.057, Color("ffbe27") if style == 0 else Color("fff4da"))
