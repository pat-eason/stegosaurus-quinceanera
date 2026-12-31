class_name Cousin
extends Puppet
## One of three tiny troublemakers, told apart by outline alone: a horned
## mastermind, a long-necked lookout and a baby stegosaurus accomplice.

const CREAM := Color("f3e3c4")
const TEAL := Color("3d9c9b")
const GOLD := Color("e7a532")
const PINK := Color("df718c")
## Neck is where the neck bones and then the head sit, from the chest up.
const LOOKS := [
	{"felt": GOLD, "scrap": CREAM, "accent": Color("c84462"), "pattern": Felt.Pattern.DOTS, "hat": Color("c84462"),
		"eyes": [0.046, 0.058], "wide": 1.12, "neck": [Vector3(0, 0.29, -0.01), Vector3(0, 0.33, -0.03)], "lean": -0.10},
	{"felt": TEAL, "scrap": CREAM, "accent": GOLD, "pattern": Felt.Pattern.GINGHAM, "hat": GOLD,
		"eyes": [0.055, 0.042], "wide": 0.9, "neck": [Vector3(0, 0.33, 0.03), Vector3(0, 0.43, 0.02), Vector3(0, 0.51, -0.05)], "lean": 0.32},
	{"felt": PINK, "scrap": CREAM, "accent": TEAL, "pattern": Felt.Pattern.GINGHAM, "hat": TEAL,
		"eyes": [0.054, 0.044], "wide": 1.0, "neck": [Vector3(0, 0.27, -0.05), Vector3(0, 0.30, -0.11)], "lean": -0.34},
]

var which := 0
## Arms in the air, tongue out.
var wild := false

var _clock := 0.0
var _head_at := Vector3.ZERO


static func create(index: int) -> Cousin:
	var cousin := Cousin.new()
	cousin.which = index
	cousin._clock = index * 1.7
	return cousin


func _ready() -> void:
	var look: Dictionary = LOOKS[which]
	var wide: float = look.wide
	bone("hips", "", Vector3(0, 0.13, 0.01))
	bone("chest", "hips", Vector3(0, 0.22, 0.0))
	var neck: Array[String] = []
	for i in look.neck.size() - 1:
		neck.append("neck%d" % (i + 1))
		bone(neck[i], "chest" if i == 0 else neck[i - 1], look.neck[i])
	_head_at = look.neck[-1]
	bone("head", neck[-1], _head_at)
	var tail := chain("tail", "hips", [Vector3(0, 0.11, 0.09), Vector3(0, 0.10, 0.16), Vector3(0, 0.15, 0.21)])
	var arms := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.09 * side * wide, 0.225, -0.03), Vector3(0.145 * side * wide, 0.20, -0.08)])
	bone("hat", "head", _head_at + Vector3(0, 0.10, 0.02))
	bone("tongue1", "head", _head_at + Vector3(0.02, -0.02, -0.13))
	bone("tongue2", "tongue1", _head_at + Vector3(0.02, -0.05, -0.15))
	finish_bones()

	var felt := Felt.material(look.felt, false)
	var cream := Felt.material(CREAM, false)
	var head_center := _head_at
	var body := Felt.scrap_body(look.felt, CREAM, Vector2(0.12, 0.20) if which != 1 else Vector2(0.10, 0.19),
		look.pattern, look.scrap, look.accent, 0.009)
	body.set_shader_parameter(&"stitch_rate", 22.0)
	var rings := [[head_center, 0.05, 0.05]]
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

	var feet := holder_at_origin("hips")
	var chest := holder_at_origin("chest")
	for side: int in [-1, 1]:
		Felt.add(feet, Felt.ball(0.055), felt, Vector3(0.075 * side * wide, 0.03, -0.045), Vector3(1, 0.62, 1.45))
		for toe: int in [-1, 0, 1]:
			Felt.add(feet, Felt.ball(0.017), cream, Vector3(0.075 * side * wide + 0.026 * toe, 0.024, -0.118))
		var arm: Array[String] = arms[side]
		noodle(arm, Vector3(0.18 * side * wide, 0.17, -0.12), 0.029, felt)
		Felt.add(holder(arm[1]), Felt.ball(0.036), cream, Vector3(0.036 * side, -0.035, -0.045))
		Felt.button(chest, Vector3(0.095 * side * wide, 0.245, -0.045), Vector3(-30, 0, -50 * side), 0.028, Color("c78c51"))
		flop(arm[0], arm[1], 0.07, 1.0, 0.18, 0.25)

	_build_head(look, felt, cream)
	_build_hat(look)
	match which:
		0: _build_horns(cream)
		2: _build_plates()
	var pink := Felt.material(Color("e8557f"), false)
	tube([[_head_at + Vector3(0.02, -0.01, -0.11), 0.017, 0.005], [_head_at + Vector3(0.02, -0.04, -0.15), 0.02, 0.005],
		[_head_at + Vector3(0.02, -0.09, -0.16), 0.012, 0.004]], ["tongue1", "tongue2"], pink, 8, 3)
	flop("tongue1", "tongue2", 0.04, 0.5, 0.1, 0.5)
	flop("tail1", "tail3", 0.05, 1.4, 0.2, 0.0)
	flop("hat", "hat", 0.15, 1.2, 0.15, 0.08, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
	if which == 1:
		flop("neck1", "head", 0.08, 1.5, 0.2, 0.2, SkeletonModifier3D.BONE_DIRECTION_MINUS_Z)
	merge_parts()


func _build_head(look: Dictionary, felt: Material, cream: Material) -> void:
	var head := holder("head")
	var big := 1.08 if which == 0 else (0.88 if which == 1 else 0.98)
	Felt.add(head, Felt.ball(0.102), Felt.material(look.felt, true, false, 0.009), Vector3(0, 0.02, 0.0), Vector3(1.05, 0.88, 0.95) * big)
	var snout := 1.4 if which == 1 else 1.1
	Felt.add(head, Felt.ball(0.07), felt, Vector3(0, -0.005, -0.085), Vector3(1.05 * big, 0.66, snout))
	Felt.add(head, Felt.ball(0.06), cream, Vector3(0, -0.035, -0.075), Vector3(1.0 * big, 0.5, snout))
	for side: int in [-1, 1]:
		var size: float = look.eyes[(side + 1) / 2]
		add_eye(head, Vector3(0.05 * side, 0.072, -0.06), size, Vector3(0.25, -0.22 * side, 0))
		Felt.add(head, Felt.ball(0.008), Felt.material(Color("4a3038"), false), Vector3(0.022 * side, 0.02, -0.08 - 0.07 * snout))


func _build_hat(look: Dictionary) -> void:
	var hat := Node3D.new()
	hat.rotation = Vector3(0.18, 0, look.lean)
	hat.position.z = 0.02
	holder("hat").add_child(hat)
	var cloth := Felt.patterned(Felt.Pattern.DOTS, look.hat, CREAM, 20.0)
	# Two cones, the upper one kinked, so it looks sewn and sat on.
	Felt.add(hat, Felt.lathe([Vector2(0.034, 0.075), Vector2(0.05, 0.03), Vector2(0.064, 0.0)], 0, 0.0, 14), cloth)
	Felt.add(hat, Felt.lathe([Vector2(0.004, 0.09), Vector2(0.018, 0.05), Vector2(0.034, 0.0)], 0, 0.0, 14), cloth,
		Vector3(0, 0.072, 0), Vector3.ONE, Vector3(0, 0, 24 * signf(look.lean)))
	Felt.stitch_ring(hat, Vector3(0, 0.008, 0), 0.064, 12, Vector3(0.024, 0.01, 0.01))
	Felt.add(hat, Felt.ball(0.027), Felt.material(CREAM, true, false, 0.009),
		Vector3(-0.038 * signf(look.lean), 0.158, 0))


## A scalloped frill and three blunt horns.
func _build_horns(cream: Material) -> void:
	var head := holder("head")
	var frill := Felt.lathe([Vector2(0.0, 0.02), Vector2(0.10, 0.018), Vector2(0.155, 0.0)], 9, 0.016, 54)
	Felt.add(head, frill, Felt.material(Color("c84462"), false), Vector3(0, 0.05, 0.055), Vector3.ONE, Vector3(-62, 0, 0))
	Felt.add(head, frill, Felt.material(GOLD, false), Vector3(0, 0.055, 0.045), Vector3(0.82, 1, 0.82), Vector3(-62, 0, 0))
	var horn := Felt.lathe([Vector2(0.0, 0.085), Vector2(0.011, 0.078), Vector2(0.021, 0.035), Vector2(0.026, 0.0)], 0, 0.0, 10)
	for side: int in [-1, 1]:
		Felt.add(head, horn, cream, Vector3(0.088 * side, 0.09, -0.01), Vector3.ONE, Vector3(-18, 0, -34 * side))
	Felt.add(head, horn, cream, Vector3(0, 0.03, -0.14), Vector3.ONE * 0.62, Vector3(-25, 0, 0))


## Baby plates down her back, like Estela's will have looked once.
func _build_plates() -> void:
	var spots := [["head", Vector3(0, 0.05, 0.085), 0.10, -0.5], ["chest", Vector3(0.012, 0.045, 0.075), 0.15, 0.55], ["hips", Vector3(-0.01, 0.06, 0.105), 0.13, 0.85]]
	for i in 3:
		var plate := Node3D.new()
		plate.position = spots[i][1]
		plate.rotation.x = absf(spots[i][3])
		holder(spots[i][0]).add_child(plate)
		var tall: float = spots[i][2]
		Felt.add(plate, Felt.leaf(tall * 0.42, tall, 0.014), Felt.material(Color("e2694f"), false))
		Felt.add(plate, Felt.leaf(tall * 0.30, tall * 0.76, 0.024), Felt.material(TEAL, false), Vector3(0, 0.008, 0))


func pose(delta: float) -> void:
	_clock += delta
	turn("head", Vector3(sin(_clock * 1.9) * 0.08, sin(_clock * 1.3) * 0.3, sin(_clock * 1.6) * 0.14))
	turn("chest", Vector3(0, 0, sin(_clock * 2.3) * 0.08))
	for side: int in [-1, 1]:
		var lift := 1.7 + sin(_clock * 14.0 + side) * 0.5 if wild else 0.35 + sin(_clock * 2.1 + side) * 0.25
		turn("arm%d_1" % side, Vector3(0, 0, lift * side))
