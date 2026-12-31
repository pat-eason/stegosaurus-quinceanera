class_name Cousin
extends Puppet
## One of three tiny troublemakers. Each has their own shape, scrap and hat.

const CREAM := Color("f3e3c4")
const LOOKS := [
	{"felt": Color("3fa3a2"), "scrap": Color("fff0d6"), "accent": Color("e0578a"), "pattern": Felt.Pattern.FLORAL, "hat": Color("f0a93a"), "eyes": [0.058, 0.043]},
	{"felt": Color("f0a93a"), "scrap": Color("fff0d6"), "accent": Color("d2553f"), "pattern": Felt.Pattern.GINGHAM, "hat": Color("a886cc"), "eyes": [0.043, 0.06]},
	{"felt": Color("e2708f"), "scrap": Color("a63e63"), "accent": Color("fff0d6"), "pattern": Felt.Pattern.DOTS, "hat": Color("3fa3a2"), "eyes": [0.054, 0.05]},
]

var which := 0
## Arms in the air, tongue out.
var wild := false

var _clock := 0.0


static func create(index: int) -> Cousin:
	var cousin := Cousin.new()
	cousin.which = index
	cousin._clock = index * 1.7
	return cousin


func _ready() -> void:
	var look: Dictionary = LOOKS[which]
	bone("hips", "", Vector3(0, 0.13, 0.01))
	bone("chest", "hips", Vector3(0, 0.23, 0.0))
	bone("head", "chest", Vector3(0, 0.33, -0.02))
	var tail := chain("tail", "hips", [Vector3(0, 0.11, 0.09), Vector3(0, 0.09, 0.15), Vector3(0, 0.10, 0.21)])
	var arms := {}
	for side: int in [-1, 1]:
		arms[side] = chain("arm%d_" % side, "chest", [Vector3(0.075 * side, 0.25, -0.02), Vector3(0.125 * side, 0.21, -0.05)])
	bone("hat", "head", Vector3(0, 0.44, 0.0))
	bone("tongue1", "head", Vector3(0.02, 0.315, -0.155))
	bone("tongue2", "tongue1", Vector3(0.02, 0.285, -0.175))
	for i in 3:
		bone("tuft%d" % i, ["head", "chest", "hips"][i], [Vector3(0, 0.38, 0.07), Vector3(0, 0.28, 0.085), Vector3(0, 0.18, 0.105)][i])
	finish_bones()

	var felt := Felt.material(look.felt, false)
	var cream := Felt.material(CREAM, false)
	var body := Felt.scrap_body(look.felt, CREAM, Vector2(0.10, 0.19), look.pattern, look.scrap, look.accent, 0.012)
	body.set_shader_parameter(&"stitch_rate", 22.0)
	tube([[Vector3(0, 0.32, -0.02), 0.06, 0.06], [Vector3(0, 0.23, 0.0), 0.085, 0.085],
		[Vector3(0, 0.13, 0.01), 0.115, 0.112], [Vector3(0, 0.045, 0.01), 0.075, 0.075]], ["head", "chest", "hips"], body, 18)
	tube([[Vector3(0, 0.12, 0.05), 0.06, 0.06], [Vector3(0, 0.09, 0.14), 0.036, 0.036],
		[Vector3(0, 0.10, 0.24), 0.006, 0.006]], tail, felt, 10)

	var feet := holder_at_origin("hips")
	for side: int in [-1, 1]:
		Felt.add(feet, Felt.ball(0.052), felt, Vector3(0.06 * side, 0.028, -0.04), Vector3(1, 0.6, 1.5))
		for toe: int in [-1, 1]:
			Felt.add(feet, Felt.ball(0.017), cream, Vector3(0.06 * side + 0.02 * toe, 0.022, -0.11))
		var arm: Array[String] = arms[side]
		noodle(arm, Vector3(0.15 * side, 0.15, -0.08), 0.026, felt)
		var hand := holder(arm[1])
		Felt.add(hand, Felt.ball(0.033), cream, Vector3(0.028 * side, -0.07, -0.035))
		flop(arm[0], arm[1], 0.07, 0.6, 0.15, 0.4)

	var head := holder("head")
	Felt.add(head, Felt.ball(0.095), Felt.material(look.felt, true, false, 0.012), Vector3(0, 0.03, -0.01), Vector3(1.05, 0.95, 1.0))
	Felt.add(head, Felt.ball(0.07), felt, Vector3(0, -0.005, -0.095), Vector3(1.05, 0.68, 1.15))
	Felt.add(head, Felt.ball(0.06), cream, Vector3(0, -0.035, -0.085), Vector3(1.0, 0.5, 1.15))
	for side: int in [-1, 1]:
		var size: float = look.eyes[(side + 1) / 2]
		add_eye(head, Vector3(0.047 * side, 0.08, -0.07), size, Vector3(0.1, -0.22 * side, 0))
		Felt.add(head, Felt.ball(0.007), Felt.material(Color("4a3038"), false), Vector3(0.02 * side, 0.015, -0.17))
	Felt.button(holder_at_origin("chest"), Vector3(0, 0.185, -0.105), Vector3(-80, 0, 0), 0.026, look.hat)

	_build_hat(look)
	_build_tufts(look)
	var pink := Felt.material(Color("e8557f"), false)
	tube([[Vector3(0.02, 0.325, -0.14), 0.017, 0.005], [Vector3(0.02, 0.29, -0.175), 0.02, 0.005],
		[Vector3(0.02, 0.245, -0.185), 0.012, 0.004]], ["tongue1", "tongue2"], pink, 8)
	flop("tongue1", "tongue2", 0.04, 0.5, 0.1, 0.5)
	flop("tail1", "tail3", 0.05, 1.2, 0.2, 0.0)
	flop("hat", "hat", 0.15, 1.0, 0.12, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)


func _build_hat(look: Dictionary) -> void:
	var hat := Node3D.new()
	hat.rotation_degrees = Vector3(8, 0, [-16, 10, 18][which])
	holder("hat").add_child(hat)
	Felt.add(hat, Felt.lathe([Vector2(0.004, 0.17), Vector2(0.03, 0.09), Vector2(0.058, 0.0)]),
		Felt.patterned(Felt.Pattern.DOTS, look.hat, Color("fff0d6"), 22.0))
	Felt.stitch_ring(hat, Vector3(0, 0.012, 0), 0.057, 12, Vector3(0.022, 0.009, 0.009))
	Felt.add(hat, Felt.ball(0.028), Felt.material(Color("fff0d6"), true, false, 0.01), Vector3(0, 0.175, 0))


## Plates, a crest or feathers, so no two outlines match.
func _build_tufts(look: Dictionary) -> void:
	var mats := [Felt.material(look.accent if which != 2 else Color("ffd98a"), false), Felt.material(look.hat, false)]
	for i in 3:
		var tuft := Node3D.new()
		tuft.rotation.x = [0.5, 0.9, 1.2][i]
		holder("tuft%d" % i).add_child(tuft)
		match which:
			0: # Baby plates.
				Felt.add(tuft, Felt.leaf(0.035, 0.09, 0.014), mats[i % 2])
			1: # One long, silly crest, then stubs.
				Felt.add(tuft, Felt.pill(0.026, 0.19 if i == 0 else 0.06), mats[0], Vector3(0, 0.05, 0))
			2: # Feathers.
				for k in 3:
					Felt.add(tuft, Felt.leaf(0.02, 0.12, 0.008), mats[k % 2], Vector3.ZERO, Vector3.ONE, Vector3(0, 0, (k - 1) * 34))
		flop("tuft%d" % i, "tuft%d" % i, 0.1, 1.0, 0.15, 0.05, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)


func pose(delta: float) -> void:
	_clock += delta
	turn("head", Vector3(sin(_clock * 1.9) * 0.08, sin(_clock * 1.3) * 0.3, sin(_clock * 1.6) * 0.14))
	turn("chest", Vector3(0, 0, sin(_clock * 2.3) * 0.08))
	for side: int in [-1, 1]:
		var lift := 2.0 + sin(_clock * 14.0 + side) * 0.5 if wild else 0.25 + sin(_clock * 2.1 + side) * 0.2
		turn("arm%d_1" % side, Vector3(0, 0, lift * side))
