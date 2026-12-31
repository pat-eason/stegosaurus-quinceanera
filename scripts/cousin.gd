class_name Cousin
extends Relative
## One of three tiny troublemakers, told apart by outline alone: a horned
## mastermind, a long-necked lookout and a baby stegosaurus accomplice.

const TEAL := Color("3d9c9b")
const GOLD := Color("e7a532")
const PINK := Color("df718c")
enum { MASTERMIND, LOOKOUT, ACCOMPLICE }

## Neck is where the neck bones and then the head sit, from the chest up.
const LOOKS := [
	{"felt": GOLD, "scrap": CREAM, "accent": Color("c84462"), "pattern": Felt.Pattern.DOTS, "hat": Color("c84462"),
		"eyes": [0.046, 0.058], "wide": 1.12, "neck": [Vector3(0, 0.34, -0.01), Vector3(0, 0.408, -0.03)], "lean": -0.08},
	{"felt": TEAL, "scrap": CREAM, "accent": GOLD, "pattern": Felt.Pattern.GINGHAM, "hat": GOLD,
		"eyes": [0.055, 0.045], "wide": 0.9, "neck": [Vector3(0, 0.44, 0.03), Vector3(0, 0.59, 0.025), Vector3(0, 0.745, -0.045)], "lean": -0.22},
	{"felt": PINK, "scrap": CREAM, "accent": TEAL, "pattern": Felt.Pattern.GINGHAM, "hat": TEAL,
		"eyes": [0.054, 0.046], "wide": 1.0, "neck": [Vector3(-0.022, 0.316, -0.05), Vector3(-0.046, 0.378, -0.10)], "lean": -0.08},
]

var which := 0
## Arms in the air, tongue out.
var wild := false

var _head_at := Vector3.ZERO
var _fork_side := 1
var _cake: Node3D
var _reach := 1.0
var _dinner := 0.001
var _playing := 1.0
var _stacking := true
var _lift_block := 0.0


static func create(index: int) -> Cousin:
	var cousin := Cousin.new()
	cousin.which = index
	cousin.clock = index * 1.7
	return cousin


func _ready() -> void:
	var look: Dictionary = LOOKS[which]
	var wide: float = look.wide
	bone("hips", "", Vector3(0, 0.13, 0.01))
	bone("chest", "hips", Vector3(0, 0.22, 0.0))
	bone("neck", "chest", Vector3(0, 0.265, 0))
	var neck: Array[String] = []
	for i in look.neck.size() - 1:
		neck.append("neck%d" % (i + 1))
		bone(neck[i], "neck" if i == 0 else neck[i - 1], look.neck[i])
	_head_at = look.neck[-1]
	bone("head", neck[-1], _head_at)
	var tail := chain("tail", "hips", [Vector3(0, 0.11, 0.09), Vector3(0, 0.10, 0.16), Vector3(0, 0.15, 0.21)])
	_fork_side = -1 if which == MASTERMIND else 1
	for side: int in [-1, 1]:
		var x := 0.09 * side * wide
		chain("arm%d_" % side, "chest", [Vector3(x, 0.249, -0.036), Vector3(x, 0.144, -0.036),
			Vector3(x, 0.039, -0.036)])
	bone("fork", "arm%d_3" % _fork_side, _rest["arm%d_3" % _fork_side])
	bone("napkin", "chest", Vector3(0, 0.286, -0.095))
	bone("blocks", "", Vector3(0, 0, -0.235))
	bone("cube", "blocks", Vector3(0, 0.235, -0.235))
	bone("jaw", "head", _head_at + Vector3(0, -0.032, -0.03))
	bone("hat", "head", _head_at + Vector3(0, 0.10, 0.02))
	var mouth := _head_at + Vector3.FORWARD * (0.025 if which == LOOKOUT else 0.0)
	bone("tongue1", "head", mouth + Vector3(0.02, -0.02, -0.13))
	bone("tongue2", "tongue1", mouth + Vector3(0.02, -0.05, -0.15))
	bone("drool", "jaw", mouth + Vector3(-0.029, -0.05, -0.134))
	finish_bones()

	var felt := Felt.material(look.felt, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(look.felt, CREAM, Vector2(0.12, 0.20) if which != LOOKOUT else Vector2(0.34, 0.45),
		look.pattern, look.scrap, look.accent, 0.009)
	body.set_shader_parameter(&"stitch_rate", 22.0)
	var rings := [[_head_at, 0.05, 0.05]]
	for i in range(look.neck.size() - 2, -1, -1):
		rings.append([look.neck[i], 0.05, 0.05])
	rings.append_array([[Vector3(0, 0.22, 0.0), 0.09 * wide, 0.088], [Vector3(0, 0.13, 0.01), 0.122 * wide, 0.118],
		[Vector3(0, 0.045, 0.01), 0.08 * wide, 0.08]])
	var spine: Array[String] = ["head"]
	for i in range(neck.size() - 1, -1, -1):
		spine.append(neck[i])
	spine.append_array(["chest", "hips"])
	tube(rings, spine, body, 16, 3)
	tube([[Vector3(0, 0.12, 0.05), 0.065, 0.065], [Vector3(0, 0.10, 0.14), 0.042, 0.042],
		[Vector3(0, 0.15, 0.21), 0.022, 0.022], [Vector3(0, 0.21, 0.22), 0.005, 0.005]], tail, felt, 10, 3)

	var wool := Felt.material(look.accent, false) if which == MASTERMIND else cream
	var feet := holder_at_origin("hips")
	var chest := holder_at_origin("chest")
	for side: int in [-1, 1]:
		Felt.add(feet, Felt.ball(0.055), felt, Vector3(0.075 * side * wide, 0.03, -0.045), Vector3(1, 0.62, 1.45))
		for toe: int in [-1, 0, 1]:
			Felt.add(feet, Felt.ball(0.017), cream, Vector3(0.075 * side * wide + 0.026 * toe, 0.024, -0.118))
		var arm: Array[String] = ["arm%d_1" % side, "arm%d_2" % side, "arm%d_3" % side]
		Felt.add(chest, Felt.ball(0.031), felt, _rest[arm[0]])
		noodle(arm, _rest[arm[2]] + Vector3.DOWN * 0.01, 0.026, felt)
		var mitten := holder(arm[2])
		Felt.add(mitten, Felt.ball(0.038), wool, Vector3.ZERO, Vector3(0.95, 1.13, 0.96))
		Felt.add(mitten, Felt.ball(0.019), wool, Vector3(-0.029 * side, 0.014, -0.014))
		Felt.button(chest, Vector3(0.095 * side * wide, 0.26, -0.058), Vector3(-55, 0, -22 * side), 0.027, Color("c78c51"))
		flop(arm[2], arm[2], 0.048, 2.2, 0.28, 0.09, SkeletonModifier3D.BONE_DIRECTION_MINUS_Y)

	_build_props()
	_build_head(look, felt, cream)
	_build_hat(look)
	if which == ACCOMPLICE:
		_build_plates(chest)
	var pink := Felt.material(Color("e8557f"), false)
	tube([[mouth + Vector3(0.02, -0.01, -0.11), 0.017, 0.005], [mouth + Vector3(0.02, -0.04, -0.15), 0.02, 0.005],
		[mouth + Vector3(0.02, -0.09, -0.16), 0.012, 0.004]], ["tongue1", "tongue2"], pink, 8, 3)
	flop("tongue1", "tongue2", 0.04, 1.0, 0.2, 0.18)
	flop("tail1", "tail3", 0.05, 1.4, 0.2, 0.0)
	# In the rehearsal room the eye target also signals a clear path to cake.
	var room := get_parent()
	while room and not room is RehearsalRoom:
		room = room.get_parent()
	if room:
		_cake = room.guests.get(&"cake")
	merge_parts()


## Everything that comes and goes has a bone, so it can stay in the shared mesh.
func _build_props() -> void:
	var blocks := holder("blocks")
	var colors := [Color("d64d63"), Color("2caaa1"), Color("ffb834")]
	var cream := Felt.material(Color("fff1ce"), false)
	for i in 3:
		var cube := holder("cube") if i == 2 else blocks
		var at := Vector3.ZERO if i == 2 else Vector3(0, 0.047 + i * 0.094, 0)
		var wood := Felt.material(colors[(i + which) % 3], false)
		Felt.add(cube, Felt.box(Vector3.ONE * 0.094), wood, at)
		Felt.add(cube, Felt.ball(0.026), cream, at + Vector3.FORWARD * 0.047, Vector3(1, 1, 0.15))

	var fork := holder("fork")
	var silver := Felt.shiny(Color("a6cdda"), 0.28)
	Felt.add(fork, Felt.pill(0.013, 0.155), silver, Vector3(0, -0.045, 0))
	Felt.add(fork, Felt.ball(0.035), silver, Vector3(0, -0.116, 0), Vector3(1, 0.61, 0.38))
	for tine in [-1, 0, 1]:
		Felt.add(fork, Felt.pill(0.008, 0.071), silver, Vector3(0.025 * tine, -0.151, 0))

	var napkin := holder("napkin")
	var red := Felt.material(Color("d8334b"), false)
	Felt.add(napkin, Felt.leaf(0.104, 0.193, 0.022), red, Vector3.ZERO, Vector3.ONE, Vector3(0, 90, 180))
	Felt.add(napkin, Felt.leaf(0.088, 0.16, 0.026), cream, Vector3(0, 0, -0.008), Vector3.ONE, Vector3(0, 90, 180))
	Felt.add(napkin, Felt.pill(0.014, 0.151), red, Vector3(0, -0.026, -0.018), Vector3.ONE, Vector3(0, 0, 90))
	var drop := holder("drool")
	var syrup := Felt.shiny(Color("5edee9"), 0.16)
	Felt.add(drop, Felt.pill(0.009, 0.09), syrup, Vector3(0, -0.04, 0))
	Felt.add(drop, Felt.ball(0.019), syrup, Vector3(0, -0.083, 0), Vector3(1, 1.4, 1))


func _build_head(look: Dictionary, felt: Material, cream: Material) -> void:
	var head := holder("head")
	if which == MASTERMIND:
		_build_horns(head, cream)
	var big := 1.08 if which == MASTERMIND else (0.88 if which == LOOKOUT else 0.98)
	Felt.add(head, Felt.ball(0.102), Felt.material(look.felt, true, false, 0.009), Vector3(0, 0.02, 0.0), Vector3(1.05, 0.88, 0.95) * big)
	var snout := 1.4 if which == LOOKOUT else 1.1
	Felt.add(head, Felt.ball(0.07), felt, Vector3(0, -0.005, -0.085), Vector3(1.05 * big, 0.66, snout))
	Felt.add(head, Felt.ball(0.061), Felt.material(Color("9b394c"), false), Vector3(0, -0.037, -0.075), Vector3(big, 0.54, snout))
	Felt.add(holder("jaw"), Felt.ball(0.06), cream, Vector3(0, -0.017, -0.048), Vector3(big, 0.43, snout))
	for side: int in [-1, 1]:
		var size: float = look.eyes[(side + 1) / 2]
		var eye := add_eye(head, Vector3(0.05 * side, 0.072, -0.06), size, Vector3(0.28, -0.19 * side, 0))
		eye.add_lid(felt, 0.06, -0.06 * side)
		Felt.add(head, Felt.ball(0.008), Felt.material(Color("4a3038"), false), Vector3(0.022 * side, 0.02, -0.08 - 0.07 * snout))
	# A smear of buttercream on one side of the nose.
	var icing := Felt.material(Color("fff6de"), false)
	var smear := Vector3(-0.041 * _fork_side, 0.023, -0.081 - snout * 0.041)
	Felt.add(head, Felt.ball(0.023), icing, smear, Vector3(1, 0.61, 1.32))
	Felt.add(head, Felt.ball(0.014), icing, smear + Vector3(-0.011 * _fork_side, -0.015, -0.012))


func _build_hat(look: Dictionary) -> void:
	# One continuous cone, buckled over under the weight of the pom.
	var height: float = [0.166, 0.263, 0.145][which]
	var bend := -signf(look.lean)
	var base := Vector3(0, -0.008, 0.014)
	var tilt := Basis.from_euler(Vector3(0.1, 0, look.lean))
	var curl := 0.034 if which == ACCOMPLICE else 0.063
	var tip := base + tilt * Vector3(curl * bend, height, 0)
	var pattern := Felt.Pattern.STRIPES if which == LOOKOUT else Felt.Pattern.DOTS
	var cloth := Felt.wrapped(pattern, look.hat, CREAM, 7.0)
	var at: Vector3 = _rest["hat"]
	var cone := tube([[at + base, 0.065, 0.065],
		[at + base + tilt * Vector3(0, height * 0.44, 0), 0.044, 0.044],
		[at + base + tilt * Vector3(0.012 * bend, height * 0.8, 0), 0.023, 0.023],
		[at + tip, 0.008, 0.008]], ["hat"], cloth, 16, 3)
	# Tube UVs measure length in units. Match it to the circumference
	# at the middle of the hat so the polka dots stay round.
	var arrays := cone.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i].y *= 3.6
	arrays[Mesh.ARRAY_TEX_UV] = uv
	cone.mesh = ArrayMesh.new()
	cone.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var hat := holder("hat")
	var trim := Felt.material(CREAM, true, false, 0.009)
	var brim := Node3D.new()
	brim.transform = Transform3D(tilt, base)
	hat.add_child(brim)
	Felt.add(brim, Felt.hoop(0.05, 0.075), trim)
	Felt.stitch_ring(brim, Vector3.ZERO, 0.074, 12, Vector3(0.022, 0.008, 0.008), false, look.hat)
	Felt.add(hat, Felt.ball(0.032), trim, tip)


## A scalloped frill and three blunt horns.
func _build_horns(head: Node3D, cream: Material) -> void:
	var frill := Felt.lathe([Vector2(0.0, 0.02), Vector2(0.10, 0.018), Vector2(0.155, 0.0)], 9, 0.016, 54)
	Felt.add(head, frill, Felt.material(Color("c84462"), false), Vector3(0, 0.05, 0.055), Vector3.ONE, Vector3(-62, 0, 0))
	Felt.add(head, frill, Felt.material(GOLD, false), Vector3(0, 0.055, 0.045), Vector3(0.82, 1, 0.82), Vector3(-62, 0, 0))
	var horn := Felt.lathe([Vector2(0.0, 0.085), Vector2(0.011, 0.078), Vector2(0.021, 0.035), Vector2(0.026, 0.0)], 0, 0.0, 10)
	for side: int in [-1, 1]:
		Felt.add(head, horn, cream, Vector3(0.088 * side, 0.09, -0.01), Vector3.ONE, Vector3(-18, 0, -34 * side))
	Felt.add(head, horn, cream, Vector3(0, 0.03, -0.14), Vector3.ONE * 0.62, Vector3(-25, 0, 0))


## Fan the baby plates round the shoulder opposite her leaning neck.
func _build_plates(chest: Node3D) -> void:
	var spots := [
		[Vector3(0.017, 0.30, 0.015), 0.212, 32],
		[Vector3(0.032, 0.271, 0.037), 0.178, 56],
		[Vector3(0.052, 0.215, 0.058), 0.139, 81],
	]
	for spot: Array in spots:
		var plate := Node3D.new()
		plate.position = spot[0]
		plate.basis = Basis(Vector3.FORWARD, deg_to_rad(spot[2])) * Basis(Vector3.UP, PI / 2)
		chest.add_child(plate)
		var tall: float = spot[1]
		Felt.add(plate, Felt.leaf(tall * 0.27, tall, 0.016), Felt.material(Color("e2694f"), false))
		Felt.add(plate, Felt.leaf(tall * 0.19, tall * 0.62, 0.028), Felt.material(Color("f0a03c"), false), Vector3(0, tall * 0.22, 0))


func pose(delta: float) -> void:
	super.pose(delta)
	# Keep the top block between the mittens, even at the top of a hop.
	if _stacking:
		var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("arm-1_3")).origin
		var floor_y := skeleton.get_bone_pose_position(skeleton.find_bone("blocks")).y
		var height := lerpf(0.235, maxf(0.235, wrist.y - floor_y), _lift_block)
		skeleton.set_bone_pose_position(skeleton.find_bone("cube"), Vector3.UP * height)
	# Hold the fork tines up, even when leaning to one side.
	if _dinner > 0.01:
		var fork := skeleton.find_bone("fork")
		var grip := skeleton.get_bone_global_pose(skeleton.get_bone_parent(fork))
		var up := Basis(Vector3.BACK, PI - _fork_side * 0.09)
		skeleton.set_bone_pose_rotation(fork, (grip.basis.inverse() * up).get_rotation_quaternion())


func act(delta: float) -> void:
	var state := mood
	var way := toward_cause()
	if mood == Mood.WAITING and is_instance_valid(_cake) and eyes[0].target.is_equal_approx(
			_cake.global_position + Vector3.UP * 0.5):
		state = Mood.UNMET
		way = to_local(eyes[0].target)
		way.y = 0
		way = way.normalized()
	var beat := sin(clock * 5.2)
	var sway := sin(clock * 2.3)
	var lift := 0.0
	var reach := 1.0
	var lids := 0.0
	var head := Vector3(0.15, 0, 0)
	var hat := Vector3(0.065 * beat - 0.25 * _drag.z, 0, 0.08 * sway + 0.25 * _drag.x)
	var shift := Vector3.ZERO
	_stacking = state in [Mood.WAITING, Mood.MET] and not wild
	var hungry := state == Mood.UNMET
	var pickup := smoothstep(-0.35, 0.96, sin(clock * (2.3 if state == Mood.WAITING else 5.2)))
	_lift_block = smoothstep(0.0, 0.32, pickup)
	if wild:
		reach = 0.8
		aim("chest", Vector3(0.12, 0, sway * 0.08))
		aim("neck", Vector3(0, 0, beat * 0.16))
		aim("jaw", Vector3(-0.52, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 0.4, 1.9 + sin(clock * 14.0 + side) * 0.52, 0.36)
	elif _stacking:
		var bored := state == Mood.WAITING
		if bored:
			lids = 0.265
			reach = 0.39 if which == LOOKOUT else 0.74
			hat.x -= 0.32
			aim("chest", Vector3(-0.095, 0, 0.04 * sway))
			aim("neck", Vector3(-0.32, 0, 0.09 * sway))
			head.x = 0.46
		else:
			lift = (beat + 1.0) * 0.029
			aim("chest", Vector3(0.09, 0, 0.04 * sway))
			aim("neck", Vector3(0.06, 0, 0.06 * sway))
			aim("jaw", Vector3(-0.4, 0, 0))
		var place := 0.99 + pickup * 0.26 if bored else 0.72 + pickup * 0.13
		for side: int in [-1, 1]:
			aim_arm(side, place, 0.03, 0.86, 0.26)
		match which:
			MASTERMIND:
				head.z = -0.15 + 0.06 * sway
				aim("cube", Vector3(0, pickup * 0.33, 0))
				eyes[0].droop = lids + 0.54 * smoothstep(0.975, 1.0, sin(clock * 1.35))
			LOOKOUT:
				var scan := tanh(2.8 * sin(clock * 1.65))
				head.y = 0.4 * scan
				head.z = -0.13 * scan
				if not bored:
					aim_arm(1, 0.27, 2.26 + 0.18 * sway, 0.2, -0.54)
			ACCOMPLICE:
				head += Vector3(0.12 * beat, 0.16, 0.12 * sway)
				aim("tail1", Vector3(0, 0.38 * beat, 0))
				aim("cube", Vector3(0, 0, pickup * 0.32 * sway))
	elif hungry:
		if not way:
			way = Vector3.FORWARD
		reach = 0.94 if which == LOOKOUT else 0.84
		var eager := 0.52 + 0.05 * beat
		shift.x = (1 - which) * 0.084 - way.x * 0.012
		hat += lean(way, 0.31)
		if which == LOOKOUT:
			shift.z = -maxf(way.z, 0.0) * 0.115
			eager = 0.24 + 0.035 * beat
			hat += lean(way, 0.21)
		aim("chest", lean(way, eager))
		aim("neck", lean(way, 0.14))
		head = Vector3(0.28, -0.77 * way.x, 0) - lean(way, 0.33)
		aim("jaw", Vector3(-0.54 + beat * 0.07, 0, 0))
		aim("drool", Vector3(0.25, 0, 0) - lean(way, eager - 0.19))
		if which == LOOKOUT:
			aim_arm(_fork_side, 2.37, 0.18, 0.58 + beat * 0.16, -0.3)
		else:
			aim_arm(_fork_side, 1.73, 0.24, 1.25 + beat * 0.18, -0.51)
		aim_arm(-_fork_side, 1.56 + beat * 0.19, 0.08, 0.6)
		aim("napkin", Vector3(0.28, 0, 0))
	else: # Limp, chin on chest and hands trailing on the floor.
		lids = 0.85
		reach = 0.38
		aim("chest", Vector3(-0.61, 0, 0))
		var fold := -0.54 if which == ACCOMPLICE else -0.77
		aim("neck", Vector3(fold, 0, (which - 1) * 0.14))
		head = Vector3(0.39, 0.06, 0.28)
		hat.x = -0.42
		aim("jaw", Vector3(-0.24, 0, 0))
		for side: int in [-1, 1]:
			aim_arm(side, 1.24, 0.19, 0.14)

	aim("head", head)
	aim("hat", hat)
	if not _stacking or which != MASTERMIND:
		eyes[0].droop = lids
	eyes[1].droop = lids
	_set_stance(delta, reach, lift, shift, hungry)


## Draw the neck in without squashing the head, and plant the tower on the
## quilt while the feet bounce. Tiny positive scales keep skin transforms valid.
func _set_stance(delta: float, reach: float, lift: float, shift: Vector3, hungry: bool) -> void:
	var blend := 1.0 - exp(-EAGERNESS * delta)
	_reach = lerpf(_reach, reach, blend)
	_dinner = lerpf(_dinner, 1.0 if hungry else 0.001, blend)
	_playing = lerpf(_playing, 1.0 if _stacking else 0.001, blend)
	shift.y = lift
	skeleton.position = skeleton.position.lerp(shift, blend)
	for joint: String in ["neck1", "head", "neck2"]:
		if _rest.has(joint):
			var id := skeleton.find_bone(joint)
			var offset := skeleton.get_bone_rest(id).origin
			offset.y *= _reach
			skeleton.set_bone_pose_position(id, offset)
	for prop: String in ["fork", "napkin", "drool"]:
		skeleton.set_bone_pose_scale(skeleton.find_bone(prop), Vector3.ONE * _dinner)
	skeleton.set_bone_pose_scale(skeleton.find_bone("blocks"), Vector3.ONE * _playing)
	skeleton.set_bone_pose_position(skeleton.find_bone("blocks"), _rest["blocks"] - Vector3.UP * (position.y + skeleton.position.y))
	var length := 1.0 if wild or hungry or which == ACCOMPLICE else 0.46
	skeleton.set_bone_pose_scale(skeleton.find_bone("tongue1"), Vector3(1, length, 1))
